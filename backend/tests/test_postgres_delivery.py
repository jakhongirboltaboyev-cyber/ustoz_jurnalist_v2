from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine,select,func
from sqlalchemy.orm import Session
from backend.cloud_migrate import migrate
from backend.app import create_app, Identity, Profile, SyncRecord, User, UserSession
from backend.community_models import ChatMessage

@pytest.fixture
def pg_system(deployment_url):
 if not deployment_url.startswith('postgresql+psycopg:'):pytest.skip('Requires dedicated local PostgreSQL test database')
 migrate(deployment_url,testing=True)
 app=create_app(deployment_url,'aud',lambda t,a:{'sub':t},testing=True,bootstrap=False,serve_web=False)
 with TestClient(app,base_url='https://testserver') as c:
  login=c.post('/v1/auth/google',json={'id_token':'postgres-only-fixture-owner'}).json()
  yield c,{'Authorization':'Bearer '+login['session_token']},login['user_id']


def test_postgres_parallel_chat_idempotence(pg_system):
 c,h,uid=pg_system
 body={'body':'Izolyatsiyalangan sinov','client_id':'parallel_same_mutation_001'}
 with ThreadPoolExecutor(max_workers=2) as pool:
  results=list(pool.map(lambda _:c.post('/v1/community/messages',headers=h,json=body),range(2)))
 assert [r.status_code for r in results]==[200,200]
 assert len(c.get('/v1/community/messages',headers=h).json()['items'])==1


def test_postgres_parallel_first_google_login(pg_system):
    client, _, _ = pg_system
    subject = 'postgres-parallel-google-fixture'
    start = Barrier(20, timeout=10)

    def login(_):
        start.wait()
        return client.post('/v1/auth/google', json={'id_token': subject})

    with ThreadPoolExecutor(max_workers=20) as pool:
        responses = list(pool.map(login, range(20)))

    assert [response.status_code for response in responses] == [200] * 20
    payloads = [response.json() for response in responses]
    users = {payload['user_id'] for payload in payloads}
    assert len(users) == 1
    assert len({payload['session_token'] for payload in payloads}) == 20
    user_id = users.pop()
    with Session(client.app.state.engine) as db:
        identity = db.scalars(select(Identity).where(
            Identity.provider == 'google', Identity.subject == subject,
        )).one()
        assert identity.user_id == user_id
        assert db.get(User, user_id) is not None
        assert db.get(Profile, user_id) is not None
        assert db.get(SyncRecord, user_id).revision == 0
        assert db.scalar(select(func.count()).select_from(UserSession).where(
            UserSession.user_id == user_id,
        )) == 20


def test_postgres_parallel_chat_rate_limit(pg_system):
 c,h,uid=pg_system
 with ThreadPoolExecutor(max_workers=2) as pool:
  results=list(pool.map(lambda i:c.post('/v1/community/messages',headers=h,json={'body':'Izolyatsiyalangan sinov','client_id':f'parallel_unique_mutation_{i:03}'}),range(2)))
 assert sorted(r.status_code for r in results)==[200,429]


def test_postgres_two_device_sync_conflict(pg_system):
 c,h,uid=pg_system
 def write(i):return c.put('/v1/sync',headers=h,json={'base_revision':0,'mutation_id':f'parallel_sync_mutation_{i:03}','snapshot':{'schemaVersion':1,'cv':{'about':f'Fixture {i}'}}})
 with ThreadPoolExecutor(max_workers=2) as pool:results=list(pool.map(write,range(2)))
 assert sorted(r.status_code for r in results)==[200,409]
 assert c.get('/v1/sync',headers=h).json()['revision']==1


def test_postgres_delete_cannot_leave_a_late_chat_message(pg_system):
 c,h,uid=pg_system
 with ThreadPoolExecutor(max_workers=2) as pool:
  sending=pool.submit(lambda:c.post('/v1/community/messages',headers=h,json={'body':'Faqat fixture','client_id':'parallel_delete_mutation_001'}))
  deleting=pool.submit(lambda:c.delete('/v1/me',headers=h))
  assert deleting.result().status_code==204
  assert sending.result().status_code in (200,401,403)
 with Session(c.app.state.engine) as s:
  assert s.get(User,uid) is None
  assert s.scalar(select(func.count(ChatMessage.id)).where(ChatMessage.user_id==uid))==0
