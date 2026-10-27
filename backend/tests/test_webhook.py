import json
from concurrent.futures import ThreadPoolExecutor
import time
from urllib.error import HTTPError, URLError

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, inspect, select, text
from sqlalchemy.orm import Session
from uvicorn.middleware.proxy_headers import ProxyHeadersMiddleware

from backend.app import create_app as local_app
from backend.cloud import create_app
from backend.cloud_config import CloudSettings
from backend.cloud_start import server_options
from backend.cloud_migrate import migrate
from backend.telegram_webhook import RetryDelivery, RejectDelivery, TelegramSender
from backend.webhook_models import WebhookUpdate

TOKEN = '123456789:synthetic-test-token-never-a-real-bot'
SECRET = 'synthetic_webhook_secret_for_tests_only_12345'
HEADER = {'X-Telegram-Bot-Api-Secret-Token':SECRET}


class Recorder:
    def __init__(self):
        self.calls=[]
        self.failure=None
    def send(self,payload):
        if self.failure: raise self.failure()
        time.sleep(0.01)
        self.calls.append(payload)


def update(uid=1, command='/start'):
    return {'update_id':uid,'message':{'chat':{'id':456,'type':'private'},'text':command}}


@pytest.fixture
def app_data(deployment_url,tmp_path):
    migrate(deployment_url,testing=True)
    web=tmp_path/'web';web.mkdir();(web/'index.html').write_text('Ustoz jurnalist test build')
    settings=CloudSettings(deployment_url,TOKEN,SECRET,'https://app.test/')
    sender=Recorder()
    app=create_app(settings=settings,sender=sender,testing=True,web_root=web)
    return app,sender,settings,web


@pytest.fixture
def client_data(app_data):
    app,sender,settings,web=app_data
    with TestClient(app,base_url='https://app.test') as c:
        yield c,sender,app


@pytest.mark.parametrize('command',['/start','/app','/help','/start@ustozjurnalistbot payload'])
def test_commands_keep_launcher(client_data,command):
    c,sender,app=client_data
    assert c.post('/telegram/webhook',json=update(command=command),headers=HEADER).status_code==200
    payload=sender.calls[0]
    assert payload['chat_id']==456
    assert payload['reply_markup']['inline_keyboard'][0][0]['web_app']['url']=='https://app.test/'
    assert 'Yana bir qadam.' in payload['text']


def test_missing_wrong_and_duplicate_secret_never_sends(client_data):
    c,sender,_=client_data
    for headers in ({},{'X-Telegram-Bot-Api-Secret-Token':'wrong'},
                    [('X-Telegram-Bot-Api-Secret-Token',SECRET),('X-Telegram-Bot-Api-Secret-Token',SECRET)]):
        assert c.post('/telegram/webhook',json=update(),headers=headers).status_code==403
    assert sender.calls==[]


@pytest.mark.parametrize('raw',['not json','[]','{"update_id":1,"update_id":2}',
                               '{"update_id":true}','{"update_id":-1}',
                               '{"update_id":9223372036854775808}',
                               '{"update_id":2,"x":NaN}', '{"update_id":2,"x":1e999}',
                               '{"update_id":2,"x":"\\ud800"}'])
def test_bad_json_and_ids_are_rejected(client_data,raw):
    c,sender,_=client_data
    assert c.post('/telegram/webhook',content=raw,headers={**HEADER,'Content-Type':'application/json'}).status_code==400
    assert sender.calls==[]


def test_size_method_content_type_and_host(client_data):
    c,sender,_=client_data
    assert c.get('/telegram/webhook',headers=HEADER).status_code==405
    assert c.post('/telegram/webhook',content='{}',headers=HEADER).status_code==415
    assert c.post('/telegram/webhook',content='x'*65537,headers={**HEADER,'Content-Type':'application/json'}).status_code==413
    assert c.post('/telegram/webhook',json=update(),headers={**HEADER,'Host':'evil.test'}).status_code==400
    assert sender.calls==[]


def test_chunked_body_limit(client_data):
    c,sender,_=client_data
    def chunks():
        for _ in range(17): yield b'x'*4096
    r=c.post('/telegram/webhook',content=chunks(),headers={**HEADER,'Content-Type':'application/json'})
    assert r.status_code==413 and sender.calls==[]


def test_deduplication_survives_app_recreation(client_data,app_data):
    c,sender,app=client_data
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).status_code==200
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).json()['duplicate'] is True
    _,_,settings,web=app_data
    restarted=create_app(settings=settings,sender=sender,testing=True,web_root=web)
    with TestClient(restarted,base_url='https://app.test') as other:
        assert other.post('/telegram/webhook',json=update(),headers=HEADER).json()['duplicate'] is True
    assert len(sender.calls)==1
    assert c.post('/telegram/webhook',json=update(command='/help'),headers=HEADER).status_code==409


def test_parallel_duplicate_updates_send_once(client_data):
    c,sender,_=client_data
    def call(_): return c.post('/telegram/webhook',json=update(),headers=HEADER).status_code
    with ThreadPoolExecutor(max_workers=6) as pool:
        assert list(pool.map(call,range(6)))==[200]*6
    assert len(sender.calls)==1


def test_retry_does_not_ack_or_leave_completed_row(client_data):
    c,sender,app=client_data
    sender.failure=RetryDelivery
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).status_code==503
    with Session(app.state.engine) as session:
        assert session.scalar(select(WebhookUpdate)) is None
    sender.failure=None
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).status_code==200
    assert len(sender.calls)==1


def test_permanent_rejection_is_consumed(client_data):
    c,sender,app=client_data
    sender.failure=RejectDelivery
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).status_code==200
    with Session(app.state.engine) as session:
        assert session.scalar(select(WebhookUpdate)).delivery=='rejected'


@pytest.mark.parametrize('message',[{}, {'text':None}, {'text':'ordinary text'},
   {'text':'/unknown'}, {'text':'/start@different_bot'},
   {'text':'/start','chat':{'id':456,'type':'group'}},
   {'text':'/start','chat':{'id':True,'type':'private'}}])
def test_irrelevant_messages_are_consumed_without_reply(client_data,message):
    c,sender,_=client_data
    value=update();value['message'].update(message)
    if not message: value.pop('message')
    assert c.post('/telegram/webhook',json=value,headers=HEADER).status_code==200
    assert sender.calls==[]


def test_readiness_and_private_files(client_data):
    c,_,app=client_data
    assert c.get('/ready').status_code==200
    for path in ('/backend/telegram.env','/backend/.env','/.git/config'):
        assert c.get(path).status_code==404
    with app.state.engine.begin() as connection:
        connection.execute(text('DROP TABLE telegram_updates'))
    assert c.get('/ready').status_code==503


def test_proxy_trust_is_explicit(app_data):
    app,_,_,_=app_data
    wrapped=ProxyHeadersMiddleware(app,trusted_hosts=['10.0.0.4'])
    with TestClient(wrapped,base_url='http://app.test',client=('10.0.0.4',123)) as c:
        assert c.get('/v1/me',headers={'X-Forwarded-Proto':'https'}).status_code==401
    with TestClient(wrapped,base_url='http://app.test',client=('10.0.0.5',123)) as c:
        assert c.get('/v1/me',headers={'X-Forwarded-Proto':'https'}).status_code==426
        assert c.get('/ready').status_code==200


def test_cloud_does_not_bootstrap_schema(deployment_url,tmp_path):
    web=tmp_path/'web';web.mkdir();(web/'index.html').write_text('test')
    app=create_app(settings=CloudSettings(deployment_url,TOKEN,SECRET,'https://app.test/'),
                   sender=Recorder(),testing=True,web_root=web)
    with pytest.raises(RuntimeError,match='migrations required'):
        with TestClient(app,base_url='https://app.test'): pass
    engine=create_engine(deployment_url)
    assert inspect(engine).get_table_names()==[]
    engine.dispose()


def test_local_factory_still_bootstraps_only_original_tables(deployment_url):
    app=local_app(deployment_url,testing=True)
    with TestClient(app,base_url='https://testserver') as c:
        assert c.get('/health').status_code==200
        assert 'telegram_updates' not in inspect(app.state.engine).get_table_names()
        assert len(inspect(app.state.engine).get_table_names())==8


@pytest.mark.parametrize('env',[{}, {'PORT':'wrong','FORWARDED_ALLOW_IPS':'127.0.0.1'},
    {'PORT':'80','FORWARDED_ALLOW_IPS':'127.0.0.1'},
    {'PORT':'10000','FORWARDED_ALLOW_IPS':'*'},
    {'PORT':'10000','FORWARDED_ALLOW_IPS':'untrusted-name'}])
def test_invalid_cloud_server_config(env):
    with pytest.raises(ValueError): server_options(env)


def test_render_runner_and_no_test_injection():
    result=server_options({'PORT':'12345','RENDER':'true','FORWARDED_ALLOW_IPS':'*'})
    assert result['host']=='0.0.0.0' and result['port']==12345 and not result['access_log']
    with pytest.raises(ValueError,match='Test injection'):
        create_app(sender=Recorder())


def test_sender_sanitizes_token_in_network_failure(monkeypatch,caplog):
    def failed(*args,**kwargs):
        raise URLError('https://api.telegram.org/bot'+TOKEN+'/sendMessage')
    monkeypatch.setattr('backend.telegram_webhook.urlopen',failed)
    with pytest.raises(RetryDelivery) as caught: TelegramSender(TOKEN).send({})
    assert TOKEN not in str(caught.value)+caplog.text


@pytest.mark.parametrize('status,error',[(429,RetryDelivery),(500,RetryDelivery),(401,RetryDelivery),(403,RejectDelivery)])
def test_sender_classifies_api_errors(monkeypatch,status,error):
    def failed(*args,**kwargs):
        raise HTTPError('redacted',status,'redacted',None,None)
    monkeypatch.setattr('backend.telegram_webhook.urlopen',failed)
    with pytest.raises(error): TelegramSender(TOKEN).send({})


def test_missing_flutter_bundle_fails_closed(deployment_url,tmp_path):
    with pytest.raises(RuntimeError,match='Compiled Flutter'):
        create_app(settings=CloudSettings(deployment_url,TOKEN,SECRET,'https://app.test/'),
                   sender=Recorder(),testing=True,web_root=tmp_path/'missing')


def test_separate_bot_ids_do_not_share_dedup_keys(client_data,app_data):
    c,sender,_=client_data
    assert c.post('/telegram/webhook',json=update(),headers=HEADER).status_code==200
    _,_,settings,web=app_data
    another=CloudSettings(settings.database_url,'987654321:synthetic-test-token-for-second-bot',
                          SECRET,settings.mini_app_url)
    app=create_app(settings=another,sender=sender,testing=True,web_root=web)
    with TestClient(app,base_url='https://app.test') as other:
        assert other.post('/telegram/webhook',json=update(),headers=HEADER).status_code==200
    assert len(sender.calls)==2
