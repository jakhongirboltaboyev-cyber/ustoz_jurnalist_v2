import hashlib
import time
from types import SimpleNamespace
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.fernet import Fernet
from fastapi.testclient import TestClient
from sqlalchemy import create_engine,select
from sqlalchemy.orm import Session
from backend.app import Base,create_app
from backend.admin_models import AdminBase
from backend.apple_auth import AppleBase,AppleCredential,AppleGateway,Challenges

class TestGateway:
 __test__=False
 def __init__(self):
  self.settings=SimpleNamespace(client_id='uz.test.fixture');self.key=Fernet.generate_key();self.fernet=Fernet(self.key);self.revoked=[]
 def verify(self,token,nonce):
  if token!='valid-apple-token':raise ValueError('Test only')
  return {'sub':'apple-unit-fixture'}
 def exchange(self,code,nonce,subject):
  if code!='valid-apple-code':raise ValueError('Test only')
  return self.fernet.encrypt(b'unit-refresh-never-production').decode()
 def revoke(self,value):self.revoked.append(value)

@pytest.fixture
def apple_system(tmp_path):
 url='sqlite:///'+str(tmp_path/'apple_test.db');engine=create_engine(url)
 Base.metadata.create_all(engine);AdminBase.metadata.create_all(engine);AppleBase.metadata.create_all(engine)
 gateway=TestGateway();app=create_app(url,'aud',lambda t,a:{'sub':t},testing=True,bootstrap=False,serve_web=False,apple_gateway=gateway)
 with TestClient(app,base_url='https://testserver') as c:yield c,engine,gateway
 engine.dispose()

def payload(c):
 challenge=c.post('/v1/auth/apple/challenge').json()
 return {k:challenge[k] for k in ['challenge_id','state']}|{'id_token':'valid-apple-token','authorization_code':'valid-apple-code'}

def test_apple_nonce_is_one_use_and_state_bound():
 pending=Challenges();c=pending.issue()
 with pytest.raises(Exception):pending.take(c['challenge_id'],'wrong-state')
 assert pending.take(c['challenge_id'],c['state'])==c['nonce_hash']
 with pytest.raises(Exception):pending.take(c['challenge_id'],c['state'])

def test_apple_login_encryption_replay_and_account_deletion(apple_system):
 c,e,g=apple_system;p=payload(c)
 response=c.post('/v1/auth/apple',json=p);assert response.status_code==200
 body=response.json();h={'Authorization':'Bearer '+body['session_token']}
 assert body['expires_at']-time.time()<86401
 assert c.post('/v1/auth/apple',json=p).status_code==401
 with Session(e) as s:
  token=s.scalar(select(AppleCredential));assert token.encrypted_refresh!='unit-refresh-never-production'
  assert g.fernet.decrypt(token.encrypted_refresh.encode())==b'unit-refresh-never-production'
 assert 'refresh' not in str(c.get('/v1/me',headers=h).json())
 assert c.delete('/v1/me',headers=h).status_code==204
 assert len(g.revoked)==1
 assert c.get('/v1/me',headers=h).status_code==401
 with Session(e) as s:assert s.scalar(select(AppleCredential)) is None

def test_apple_identity_cannot_be_taken_by_another_account(apple_system):
 c,e,g=apple_system
 c.post('/v1/auth/apple',json=payload(c))
 other=c.post('/v1/auth/google',json={'id_token':'google-other-fixture'}).json()
 h={'Authorization':'Bearer '+other['session_token']}
 assert c.post('/v1/auth/link/apple',headers=h,json=payload(c)).status_code==409

def test_apple_disabled_is_not_fake_login(tmp_path):
 url='sqlite:///'+str(tmp_path/'disabled.db');e=create_engine(url);Base.metadata.create_all(e);AdminBase.metadata.create_all(e)
 with TestClient(create_app(url,'aud',testing=True,bootstrap=False,serve_web=False),base_url='https://testserver') as c:
  assert c.post('/v1/auth/apple/challenge').status_code==503
 e.dispose()

@pytest.mark.parametrize('changed',[{'iss':'https://evil.test'},{'aud':'other-client'},{'exp':1},{'nonce':'wrong'}])
def test_real_signature_verifier_rejects_bad_claims(changed):
 private=rsa.generate_private_key(public_exponent=65537,key_size=2048)
 gateway=object.__new__(AppleGateway);gateway.settings=SimpleNamespace(client_id='uz.test.fixture')
 gateway.keys=SimpleNamespace(get_signing_key_from_jwt=lambda t:SimpleNamespace(key=private.public_key()))
 claims={'sub':'subject','iss':'https://appleid.apple.com','aud':'uz.test.fixture','iat':int(time.time()),'exp':int(time.time())+300,'nonce':'expected'}|changed
 token=jwt.encode(claims,private,algorithm='RS256',headers={'kid':'unit-key'})
 with pytest.raises(Exception):gateway.verify(token,'expected')

def test_real_signature_verifier_accepts_only_valid_rs256():
 private=rsa.generate_private_key(public_exponent=65537,key_size=2048)
 gateway=object.__new__(AppleGateway);gateway.settings=SimpleNamespace(client_id='uz.test.fixture')
 gateway.keys=SimpleNamespace(get_signing_key_from_jwt=lambda t:SimpleNamespace(key=private.public_key()))
 claims={'sub':'subject','iss':'https://appleid.apple.com','aud':'uz.test.fixture','iat':int(time.time()),'exp':int(time.time())+300,'nonce':'expected'}
 assert gateway.verify(jwt.encode(claims,private,algorithm='RS256'),'expected')['sub']=='subject'
 with pytest.raises(Exception):gateway.verify(jwt.encode(claims,None,algorithm='none'),'expected')


def test_apple_outage_does_not_prevent_personal_data_deletion(apple_system):
 c,e,g=apple_system
 body=c.post('/v1/auth/apple',json=payload(c)).json()
 def unavailable(value):raise TimeoutError('Test provider outage')
 g.revoke=unavailable
 h={'Authorization':'Bearer '+body['session_token']}
 response=c.delete('/v1/me',headers=h)
 assert response.status_code==204 and response.headers['x-apple-revocation']=='manual'
 assert c.get('/v1/me',headers=h).status_code==401
 with Session(e) as s:assert s.scalar(select(AppleCredential)) is None
