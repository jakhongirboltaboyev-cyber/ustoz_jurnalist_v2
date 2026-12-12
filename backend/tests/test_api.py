import time
import os
from sqlalchemy import create_engine
from backend.app import Base
from unittest.mock import patch

import pytest
from fastapi.testclient import TestClient
from backend.app import create_app, verify_google


@pytest.fixture
def client(tmp_path):
    def verify(token, aud):
        if token == 'invalid-token':
            raise ValueError()
        return {'sub': token, 'aud': aud}
    url = os.environ.get('ACCOUNT_TEST_DATABASE_URL') or ('sqlite:///'+str(tmp_path/'test.db'))
    if not url.startswith('sqlite:'):
        assert url.rsplit('/',1)[-1].endswith('_test'), 'Only a dedicated test database may be reset'
        engine=create_engine(url); Base.metadata.drop_all(engine); engine.dispose()
    app = create_app(url, 'test-audience', verify, testing=True)
    with TestClient(app, base_url='https://testserver') as c:
        yield c


def login(c, name='google-subject-A'):
    r = c.post('/v1/auth/google', json={'id_token': name})
    assert r.status_code == 200
    return r.json(), {'Authorization': 'Bearer '+r.json()['session_token']}


def test_login_stable_subject_and_logout(client):
    a, h = login(client)
    b, _ = login(client)
    assert a['user_id'] == b['user_id']
    assert a['session_token'] != b['session_token']
    assert client.get('/v1/me', headers=h).status_code == 200
    assert client.post('/v1/auth/logout', headers=h).status_code == 204
    assert client.post('/v1/auth/logout', headers=h).status_code == 204
    assert client.get('/v1/me', headers=h).status_code == 401


def test_invalid_and_missing_token(client):
    assert client.get('/v1/me').status_code == 401
    assert client.post('/v1/auth/google', json={'id_token':'invalid-token'}).status_code == 401
    assert client.get('/v1/me', headers={'Authorization':'Bearer wrong'}).status_code == 401


def test_unique_nickname_and_private_response(client):
    _, h = login(client)
    _, other = login(client, 'google-subject-B')
    assert client.put('/v1/me/nickname', headers=h, json={'nickname':'Jahongir'}).status_code == 200
    assert client.put('/v1/me/nickname', headers=other, json={'nickname':'jahongir'}).status_code == 409
    assert client.put('/v1/me/nickname', headers=h, json={'nickname':'<bad>'}).status_code == 422
    assert 'email' not in client.get('/v1/me', headers=h).json()


def test_sync_isolation_retry_and_conflict(client):
    _, h = login(client)
    _, other = login(client, 'google-subject-B')
    body = {'base_revision':0,'mutation_id':'mutation-00000001',
            'snapshot':{'schemaVersion':1,'cv':{'name':'Private'},'attempts':[{'id':'one'}]}}
    assert client.put('/v1/sync', headers=h, json=body).json() == {'revision':1}
    assert client.put('/v1/sync', headers=h, json=body).json() == {'revision':1}
    assert client.get('/v1/sync', headers=h).json()['snapshot'] == body['snapshot']
    assert client.get('/v1/sync', headers=other).json()['snapshot'] is None
    body['mutation_id']='mutation-00000002'
    assert client.put('/v1/sync', headers=h, json=body).status_code == 409
    assert client.get('/v1/sync?user_id=other', headers=h).json()['snapshot']['cv']['name']=='Private'
    assert client.put('/v1/sync', headers=h, json={**body,'user_id':'other'}).status_code == 422


def test_delayed_mutation_cannot_replace_newer_revision(client):
    _, headers = login(client)
    first = {'base_revision': 0, 'mutation_id': 'mutation-replay-001',
             'snapshot': {'schemaVersion': 1, 'cv': {'about': 'first'}}}
    second = {'base_revision': 1, 'mutation_id': 'mutation-replay-002',
              'snapshot': {'schemaVersion': 1, 'cv': {'about': 'second'}}}
    assert client.put('/v1/sync', headers=headers, json=first).json() == {'revision': 1}
    assert client.put('/v1/sync', headers=headers, json=second).json() == {'revision': 2}
    assert client.put('/v1/sync', headers=headers, json=first).status_code == 409
    assert client.get('/v1/sync', headers=headers).json() == {
        'revision': 2, 'snapshot': second['snapshot'],
    }


def test_same_mutation_cannot_change_payload(client):
    _,h=login(client)
    body={'base_revision':0,'mutation_id':'mutation-00000001','snapshot':{'schemaVersion':1}}
    assert client.put('/v1/sync', headers=h,json=body).status_code==200
    body['snapshot']['cv']={'private':'changed'}
    assert client.put('/v1/sync', headers=h,json=body).status_code==409


def test_delete_account_revokes_all_sessions(client):
    account,h=login(client)
    _,h2=login(client)
    assert client.delete('/v1/me',headers=h).status_code==204
    assert client.get('/v1/me',headers=h2).status_code==401
    new,_=login(client)
    assert new['user_id']!=account['user_id']


def test_http_rejected_and_health_allowed(client):
    assert client.get('http://testserver/v1/me').status_code==426
    assert client.get('http://testserver/health').status_code==200
    assert client.get('/v1/me').headers['cache-control']=='no-store'


@pytest.mark.parametrize('field,value',[('aud','wrong'),('iss','evil'),('exp',0),('sub','')])
def test_google_claims_must_match(field,value):
    claims={'sub':'stable','aud':'expected','iss':'https://accounts.google.com','exp':time.time()+1000}
    claims[field]=value
    with patch('backend.app.id_token.verify_oauth2_token',return_value=claims):
        with pytest.raises(ValueError):verify_google('signed-token','expected')


def test_google_verifier_signature_failure_propagates():
    with patch('backend.app.id_token.verify_oauth2_token',side_effect=ValueError('bad signature')):
        with pytest.raises(ValueError):verify_google('tampered','expected')


def test_production_refuses_sqlite():
    with pytest.raises(RuntimeError):create_app('sqlite:///bad.db','aud')


def test_expired_session_is_rejected(client):
    _,headers=login(client)
    now=time.time()
    with patch('backend.app.time.time',return_value=now+32*86400):
        assert client.get('/v1/me',headers=headers).status_code==401


def test_snapshot_structure_rejected(client):
    _,h=login(client)
    assert client.put('/v1/sync',headers=h,json={'base_revision':0,'mutation_id':'mutation-00000001','snapshot':{'schemaVersion':1,'cv':'not-an-object'}}).status_code==422
