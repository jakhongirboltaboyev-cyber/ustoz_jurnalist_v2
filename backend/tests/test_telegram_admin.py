import json
import pytest
from backend.cloud_config import CloudSettings
from backend.telegram_admin import apply_webhook


@pytest.fixture
def admin_data(monkeypatch,tmp_path):
    calls=[]
    state={'url':'https://old.test/hook','menu':{'type':'commands'}}
    class FakeBot:
        def __init__(self,*args): pass
        def call(self,method,data=None):
            calls.append((method,data))
            if method=='getMe': return {'is_bot':True,'username':'ustozjurnalistbot'}
            if method=='getWebhookInfo': return {'url':state['url']}
            if method=='getChatMenuButton': return state['menu']
            if method=='getMyCommands': return []
            if method=='setWebhook': state['url']=data['url']
            if method=='deleteWebhook': state['url']=''
            if method=='setChatMenuButton': state['menu']=data['menu_button']
            return True
    monkeypatch.setattr('backend.telegram_admin.Bot',FakeBot)
    monkeypatch.setattr('backend.telegram_admin.ensure_ready',lambda _:None)
    settings=CloudSettings('unused','123456789:synthetic-test-token-never-a-real-bot',
        'synthetic_webhook_secret_for_tests_only_12345','https://app.test/')
    return settings,calls,tmp_path,state


def test_admin_requires_confirmation_without_mutation(admin_data):
    settings,calls,folder,_=admin_data
    with pytest.raises(ValueError):
        apply_webhook(settings,confirm_bot='wrong',backup_dir=folder)
    assert calls==[]


def test_manual_apply_keeps_pending_and_private_backup(admin_data):
    settings,calls,folder,_=admin_data
    apply_webhook(settings,confirm_bot='ustozjurnalistbot',backup_dir=folder)
    payload=next(data for method,data in calls if method=='setWebhook')
    assert payload['url']=='https://app.test/telegram/webhook'
    assert payload['drop_pending_updates'] is False and payload['max_connections']==2
    assert payload['secret_token']==settings.webhook_secret
    backup=next(folder.glob('webhook-before-*.json'))
    assert backup.stat().st_mode & 0o777 == 0o600
    assert json.loads(backup.read_text())['webhook']['url']=='https://old.test/hook'


def test_manual_removal_does_not_drop_updates(admin_data):
    settings,calls,folder,_=admin_data
    apply_webhook(settings,confirm_bot='ustozjurnalistbot',backup_dir=folder,remove=True)
    assert ('deleteWebhook',{'drop_pending_updates':False}) in calls
    assert not any(method=='setWebhook' for method,_ in calls)


def test_unready_cloud_never_changes_bot(admin_data,monkeypatch):
    settings,calls,folder,_=admin_data
    def fail(_): raise RuntimeError('not ready')
    monkeypatch.setattr('backend.telegram_admin.ensure_ready',fail)
    with pytest.raises(RuntimeError):
        apply_webhook(settings,confirm_bot='ustozjurnalistbot',backup_dir=folder)
    assert [m for m,_ in calls]==['getMe']
