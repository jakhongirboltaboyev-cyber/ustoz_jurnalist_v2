import hashlib
import hmac
import json
import time
from urllib.parse import urlencode

import pytest
from fastapi.testclient import TestClient
from backend.app import create_app
from backend.telegram_auth import verify_telegram

TOKEN = '123456789:synthetic-test-token-never-a-real-bot'


def launch(uid=123456, **extra):
    fields = {'auth_date': str(int(time.time())),
              'user': json.dumps({'id': uid, 'first_name': 'Test'}, ensure_ascii=False),
              'query_id': 'synthetic-fixture', **extra}
    secret = hmac.new(b'WebAppData', TOKEN.encode(), hashlib.sha256).digest()
    fields['hash'] = hmac.new(secret, '\n'.join(f'{k}={v}' for k,v in sorted(fields.items())).encode(),
                              hashlib.sha256).hexdigest()
    return urlencode(fields)


def test_signature_date_encoding_and_duplicate_protection():
    raw = launch()
    assert verify_telegram(raw, TOKEN)['id'] == 123456
    assert verify_telegram(launch(signature='signed-field'), TOKEN)['id'] == 123456
    invalid = [raw.replace('Test', 'Evil'), raw+'&auth_date=1', raw+'&hash=0',
               launch(auth_date=str(int(time.time())-301)),
               launch(auth_date=str(int(time.time())+60)),
               launch(user='{"id":1,"id":2}'), launch(uid=True), launch(uid=-1),
               launch(user='[]'), raw.replace('user=', 'user=%XX')]
    for value in invalid:
        with pytest.raises((ValueError, TypeError)):
            verify_telegram(value, TOKEN)
    with pytest.raises(ValueError):
        verify_telegram(raw, 'different-bot-token')


def test_telegram_sessions_stable_private_and_revocable(tmp_path):
    app = create_app('sqlite:///'+str(tmp_path/'telegram.db'), testing=True,
                     telegram_token=TOKEN)
    with TestClient(app, base_url='https://testserver') as c:
        assert c.post('/v1/auth/telegram', json={'init_data':launch()+'x'}).status_code == 401
        a = c.post('/v1/auth/telegram', json={'init_data':launch()}).json()
        b = c.post('/v1/auth/telegram', json={'init_data':launch()}).json()
        other = c.post('/v1/auth/telegram', json={'init_data':launch(uid=789)}).json()
        assert a['user_id'] == b['user_id'] != other['user_id']
        assert a['session_token'] != b['session_token']
        headers = {'Authorization':'Bearer '+a['session_token']}
        assert c.get('/v1/me', headers=headers).json() == {
            'user_id':a['user_id'], 'nickname':None, 'avatar':None}
        assert c.get('/v1/sync', headers=headers).json()['snapshot'] is None
        assert c.post('/v1/auth/logout', headers=headers).status_code == 204
        assert c.get('/v1/me', headers=headers).status_code == 401


def test_unconfigured_bot_and_plaintext_rejected(tmp_path, monkeypatch):
    monkeypatch.delenv('TELEGRAM_BOT_TOKEN', raising=False)
    app = create_app('sqlite:///'+str(tmp_path/'missing.db'), testing=True)
    with TestClient(app, base_url='https://testserver') as c:
        assert c.post('/v1/auth/telegram', json={'init_data':launch()}).status_code == 503
    with TestClient(app, base_url='http://testserver') as c:
        assert c.post('/v1/auth/telegram', json={'init_data':launch()}).status_code == 426


def test_bot_menu_replacement_preserves_pending_updates(monkeypatch, tmp_path):
    from backend.telegram_bot import Bot
    monkeypatch.setattr('pathlib.Path.home', lambda: tmp_path)
    calls = []
    bot = Bot(TOKEN, 'https://example.org/')
    def api(method, data=None):
        calls.append((method, data))
        return {'getMe':{'username':'ustozjurnalistbot','is_bot':True},
                'getWebhookInfo':{'url':'https://previous.example/hook'},
                'getMyCommands':[], 'getChatMenuButton':{'type':'default'}}.get(method, True)
    bot.call = api
    with pytest.raises(ValueError, match='Existing webhook'):
        bot.configure()
    assert not any(method == 'deleteWebhook' for method, _ in calls)
    calls.clear()
    bot.configure(replace_webhook=True)
    assert ('deleteWebhook', {'drop_pending_updates':False}) in calls
    menu = next(data for method,data in calls if method == 'setChatMenuButton')
    assert menu['menu_button']['web_app']['url'] == 'https://example.org/'
    backups = list(tmp_path.rglob('before-*.json'))
    assert len(backups) == 2
    assert all(f.stat().st_mode & 0o777 == 0o600 for f in backups)


def test_bot_refuses_token_from_other_bot():
    from backend.telegram_bot import Bot
    bot = Bot(TOKEN, 'https://example.org/')
    bot.call = lambda *args: {'username':'other_bot','is_bot':True}
    with pytest.raises(ValueError, match='does not belong'):
        bot.verify()


def test_same_subject_never_merges_google_and_telegram(tmp_path):
    app = create_app('sqlite:///'+str(tmp_path/'providers.db'), 'test-audience',
        lambda token, aud: {'sub':'123456'}, testing=True, telegram_token=TOKEN)
    with TestClient(app, base_url='https://testserver') as c:
        google = c.post('/v1/auth/google',json={'id_token':'synthetic-id-token'}).json()
        telegram = c.post('/v1/auth/telegram',json={'init_data':launch(uid=123456)}).json()
        assert google['user_id'] != telegram['user_id']


def test_static_build_exposes_no_private_project_files(tmp_path):
    from pathlib import Path
    root = Path(__file__).resolve().parents[2]/'build/web'
    if not root.is_dir():
        pytest.skip('Requires flutter build web')
    app = create_app('sqlite:///'+str(tmp_path/'static.db'),testing=True)
    with TestClient(app,base_url='https://testserver') as c:
        page = c.get('/')
        assert page.status_code == 200 and 'Ustoz jurnalist' in page.text
        assert page.headers['x-content-type-options'] == 'nosniff'
        for path in ('/backend/.env','/backend/telegram.env','/.git/config','/pubspec.yaml'):
            assert c.get(path).status_code == 404


def test_verification_can_precede_public_url_configuration():
    from backend.telegram_bot import Bot
    bot = Bot(TOKEN, '')
    bot.call = lambda *args: {'username':'ustozjurnalistbot','is_bot':True}
    assert bot.verify()['username'] == 'ustozjurnalistbot'
    with pytest.raises(ValueError, match='Public HTTPS'):
        bot.configure()
    with pytest.raises(ValueError, match='Public HTTPS'):
        bot.run()
