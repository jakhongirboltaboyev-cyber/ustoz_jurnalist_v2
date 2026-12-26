"""Render edge policy: only isolated DBs, synthetic tokens and mocked Google keys."""
import hashlib
import hmac
import json
import time
from urllib.parse import urlencode
from unittest.mock import patch

import pytest
from fastapi import Request
from fastapi.testclient import TestClient
from uvicorn import Config

from backend.app import create_app as local_app
from backend.cloud import create_app
from backend.cloud_config import CloudSettings
from backend.cloud_migrate import migrate
from backend.cloud_start import server_options
from backend.cloud_transport import public_origin, transport_mode, RENDER_EDGE

TOKEN = '123456789:synthetic-test-token-never-a-real-bot'
SECRET = 'synthetic_webhook_secret_for_tests_only_12345'
FORGED = {'X-Forwarded-Proto': 'https', 'X-Forwarded-Host': 'evil.test',
          'X-Forwarded-For': '198.51.100.12', 'X-Forwarded-Port': '443',
          'Forwarded': 'for=198.51.100.12;proto=https;host=evil.test',
          'X-Real-IP': '198.51.100.12'}


@pytest.fixture
def edge_app(deployment_url, tmp_path, monkeypatch):
    monkeypatch.setenv('GOOGLE_WEB_CLIENT_ID', 'synthetic-google-audience')
    migrate(deployment_url, testing=True)
    web = tmp_path / 'web'
    (web / 'chapter').mkdir(parents=True)
    (web / 'index.html').write_text('Synthetic Flutter build')
    (web / 'chapter/index.html').write_text('Synthetic lesson')
    class Sender:
        def __init__(self): self.calls = []
        def send(self, value): self.calls.append(value)
    sender = Sender()
    settings = CloudSettings(deployment_url, TOKEN, SECRET, 'https://app.test/', transport=RENDER_EDGE)
    app = create_app(settings=settings, testing=True, sender=sender, web_root=web)
    app.state.test_sender = sender
    @app.get('/scope')
    async def scope(request: Request):
        return {'scheme': request.url.scheme, 'client': request.client.host,
                'headers': dict(request.headers)}
    # Insert before the static mount, solely in this test app.
    route = app.router.routes.pop()
    app.router.routes.insert(-1, route)
    return app


@pytest.mark.parametrize('old_value', [None, '*', 'untrusted-name', '0.0.0.0/0'])
def test_render_runner_disables_proxy_processing_regardless_of_legacy_env(old_value):
    env = {'RENDER': 'true', 'CLOUD_TRANSPORT_MODE': RENDER_EDGE, 'PORT': '12345'}
    if old_value is not None: env['FORWARDED_ALLOW_IPS'] = old_value
    options = server_options(env)
    assert options['proxy_headers'] is False and options['forwarded_allow_ips'] == ''
    assert options['host'] == '0.0.0.0' and options['port'] == 12345
    assert options['access_log'] is False and options['workers'] == 1


def test_edge_policy_requires_explicit_operator_opt_in_and_render_marker():
    assert transport_mode({}) == 'direct-https'
    assert transport_mode({'RENDER': 'true'}) == 'direct-https'
    for env in ({'CLOUD_TRANSPORT_MODE': RENDER_EDGE}, {'CLOUD_TRANSPORT_MODE': 'typo'}):
        with pytest.raises(ValueError): server_options(env)


@pytest.mark.parametrize('url', ['http://app.test', 'https://*.test', 'https://user:pass@app.test',
    'https://app.test/path', 'https://app.test?x=1', 'https://app.test#x',
    'https://app.test?', 'https://app.test#', 'https://app.test:8443',
    'https://app.test:', 'https://127.0.0.1', 'https://localhost',
    'https://app.test\\evil.test', 'https://app.test\n', 'https://.test'])
def test_origin_must_be_fixed_public_https_dns_origin(url):
    with pytest.raises(ValueError): public_origin(url)


def test_public_origin_canonicalizes_only_safe_host_and_default_port():
    assert public_origin('https://APP.TEST:443/') == 'https://app.test'


@pytest.mark.parametrize('scheme', ['http', 'https'])
@pytest.mark.parametrize('forwarded_proto', ['http', 'https', 'invalid'])
def test_real_uvicorn_options_ignore_forwarded_claims(edge_app, monkeypatch, scheme, forwarded_proto):
    monkeypatch.setenv('FORWARDED_ALLOW_IPS', '*')
    config = Config(edge_app, **server_options({'RENDER': 'true', 'CLOUD_TRANSPORT_MODE': RENDER_EDGE}))
    config.load()
    with TestClient(config.loaded_app, base_url=scheme+'://app.test', client=('10.20.30.4', 123)) as client:
        response = client.get('/scope', headers={**FORGED, 'X-Forwarded-Proto': forwarded_proto})
        assert response.status_code == 200
        data = response.json()
        assert data['scheme'] == scheme and data['client'] == '10.20.30.4'
        assert not any(k.startswith('x-forwarded-') or k in ('forwarded', 'x-real-ip') for k in data['headers'])
        assert response.headers['strict-transport-security'] == 'max-age=31536000'
        assert client.get('/v1/me', headers=FORGED).status_code == 401
        assert client.get('/ready', headers=FORGED).status_code == 200
        redirect = client.get('/chapter', headers=FORGED, follow_redirects=False)
        assert redirect.headers['location'] == 'https://app.test/chapter/'


def test_wrong_and_duplicate_host_cannot_be_repaired_with_forwarded_host(edge_app):
    with TestClient(edge_app, base_url='http://app.test') as client:
        for host in ('evil.test', 'app.test.evil.test', 'www.app.test'):
            assert client.get('/', headers={**FORGED, 'Host': host,
                                           'X-Forwarded-Host': 'app.test'}).status_code == 400
        assert client.get('/', headers=[('Host', 'app.test'), ('Host', 'evil.test')]).status_code == 400


def test_local_https_policy_unchanged_by_render_environment(tmp_path, monkeypatch):
    monkeypatch.setenv('CLOUD_TRANSPORT_MODE', RENDER_EDGE)
    monkeypatch.setenv('RENDER', 'true')
    app = local_app('sqlite:///'+str(tmp_path/'local.db'), testing=True)
    with TestClient(app, base_url='http://testserver') as client:
        assert client.get('/v1/me', headers=FORGED).status_code == 426
        assert client.get('/health').status_code == 200
        assert client.get('https://testserver/v1/me').status_code == 401


def claims():
    return {'sub': 'synthetic-google-subject', 'aud': 'synthetic-google-audience',
            'iss': 'https://accounts.google.com', 'exp': time.time()+1000}


@pytest.mark.parametrize('bad', ['signature', 'aud', 'iss', 'exp', 'sub'])
def test_google_rejects_bad_tokens_in_edge_mode_despite_forwarded_headers(edge_app, bad):
    value = claims()
    if bad != 'signature': value[bad] = 0 if bad == 'exp' else ''
    with TestClient(edge_app, base_url='http://app.test') as client, \
            patch('backend.app.id_token.verify_oauth2_token', return_value=value,
                  side_effect=ValueError('synthetic invalid signature') if bad == 'signature' else None):
        assert client.post('/v1/auth/google', json={'id_token': 'synthetic-id-token'}, headers=FORGED).status_code == 401


def test_google_valid_id_token_creates_real_session_in_edge_mode(edge_app):
    with TestClient(edge_app, base_url='http://app.test') as client, \
            patch('backend.app.id_token.verify_oauth2_token', return_value=claims()) as verify:
        response = client.post('/v1/auth/google', json={'id_token': 'synthetic-id-token'}, headers=FORGED)
        assert response.status_code == 200
        assert verify.call_args.kwargs['audience'] == 'synthetic-google-audience'
        auth = {'Authorization': 'Bearer '+response.json()['session_token']}
        assert client.get('/v1/me', headers={**FORGED, **auth}).status_code == 200


def test_webhook_secret_validation_dedup_and_public_url_in_edge_mode(edge_app):
    body = {'update_id': 123, 'message': {'chat': {'id': 456, 'type': 'private'}, 'text': '/start'}}
    with TestClient(edge_app, base_url='http://app.test') as client:
        assert client.post('/telegram/webhook', json=body, headers=FORGED).status_code == 403
        assert client.post('/telegram/webhook', json=body,
                           headers={**FORGED, 'X-Telegram-Bot-Api-Secret-Token': 'wrong'}).status_code == 403
        headers = {**FORGED, 'X-Telegram-Bot-Api-Secret-Token': SECRET}
        assert client.get('/telegram/webhook', headers=headers).status_code == 405
        assert client.post('/telegram/webhook', content='x', headers=headers).status_code == 415
        assert client.post('/telegram/webhook', json=body, headers=headers).status_code == 200
        assert client.post('/telegram/webhook', json=body, headers=headers).status_code == 200
        assert len(edge_app.state.test_sender.calls) == 1
        sent = edge_app.state.test_sender.calls[0]
        assert sent['reply_markup']['inline_keyboard'][0][0]['web_app']['url'] == 'https://ustoz-jurnalist-mini.pages.dev/'


def init_data():
    fields = {'auth_date': str(int(time.time())), 'query_id': 'synthetic-edge',
              'user': json.dumps({'id': 456, 'first_name': 'Synthetic'})}
    secret = hmac.new(b'WebAppData', TOKEN.encode(), hashlib.sha256).digest()
    fields['hash'] = hmac.new(secret, '\n'.join(f'{k}={v}' for k,v in sorted(fields.items())).encode(),
                              hashlib.sha256).hexdigest()
    return urlencode(fields)


def test_telegram_miniapp_hmac_is_still_required_in_edge_mode(edge_app):
    with TestClient(edge_app, base_url='http://app.test') as client:
        data = init_data()
        assert client.post('/v1/auth/telegram', json={'init_data': data+'x'}, headers=FORGED).status_code == 401
        assert client.post('/v1/auth/telegram', json={'init_data': data}, headers=FORGED).status_code == 200


def test_environment_settings_wire_edge_policy_and_canonical_origin():
    env = {
        'DATABASE_URL': 'postgresql+psycopg://user:synthetic@db.neon.tech/test?sslmode=verify-full',
        'TELEGRAM_BOT_TOKEN': TOKEN, 'TELEGRAM_WEBHOOK_SECRET': SECRET,
        'TELEGRAM_MINI_APP_URL': 'https://APP.TEST:443/',
        'RENDER': 'true', 'CLOUD_TRANSPORT_MODE': RENDER_EDGE,
    }
    settings = CloudSettings.from_environ(env)
    assert settings.transport == RENDER_EDGE
    assert settings.mini_app_url == 'https://app.test/'
    del env['RENDER']
    with pytest.raises(ValueError, match='Render'):
        CloudSettings.from_environ(env)


@pytest.mark.parametrize('path', ['/', '/index.html'])
def test_legacy_launch(edge_app, path):
    with TestClient(edge_app, base_url='https://app.test') as client:
        for method in ('GET', 'HEAD'):
            response = client.request(method, path + '?url=https://evil.test', headers=FORGED,
                                      follow_redirects=False)
            assert response.status_code == 307
            assert response.headers['location'] == 'https://ustoz-jurnalist-mini.pages.dev/'
            assert 'no-store' in response.headers['cache-control']
