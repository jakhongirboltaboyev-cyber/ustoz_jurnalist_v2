import hashlib
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session
from backend.app import create_app, Profile

def test_username_avatar_and_session_ownership(tmp_path):
 def verifier(t,a):return {'sub':t,'aud':a,'picture':'https://lh3.googleusercontent.com/new'}
 app=create_app('sqlite:///'+str(tmp_path/'a.sqlite'),'test',verifier,testing=True,serve_web=False)
 with TestClient(app,base_url='https://testserver') as c:
  def login(sub):
   r=c.post('/v1/auth/google',json={'id_token':sub});assert r.status_code==200
   b=r.json();return b['user_id'],{'Authorization':'Bearer '+b['session_token']}
  uid,a=login('test-google-subject-one');same,b=login('test-google-subject-one');other,h=login('test-google-subject-two')
  assert uid==same and uid!=other
  nickname=c.get('/v1/me',headers=a).json()['nickname'];assert nickname.startswith('uj_') and 4<=len(nickname)<=24
  for value in ['ADMIN','support','system','ustozjurnalist','abc','a b c','<bad>']:
   assert c.put('/v1/me/nickname',headers=a,json={'nickname':value}).status_code==422
  assert c.put('/v1/me/nickname',headers=a,json={'nickname':'Test_User'}).status_code==200
  assert c.get('/v1/me/nickname/availability',params={'value':'TEST_USER'},headers=h).json()['available'] is False
  assert c.put('/v1/me/nickname',headers=h,json={'nickname':'test_user'}).status_code==409
  with Session(app.state.engine)as db:
   db.get(Profile,uid).avatar='https://example.invalid/owned-avatar';db.commit()
  login('test-google-subject-one')
  assert c.get('/v1/me',headers=a).json()['avatar']=='https://example.invalid/owned-avatar'
  rows=c.get('/v1/me/sessions',headers=a).json()['sessions'];assert len(rows)==3
  assert all(set(r)=={'expires_at','current'}for r in rows)
  assert c.post('/v1/me/sessions/revoke-others',headers=a).status_code==204
  assert c.get('/v1/me',headers=a).status_code==200
  assert c.get('/v1/me',headers=b).status_code==401
  assert c.get('/v1/me',headers=h).status_code==200
  assert c.get('/v1/me/sessions').status_code==401

def test_owner_binding_rejects_other_privileged_role(tmp_path):
 from backend.admin_models import AdminBase,UserRole
 app=create_app('sqlite:///'+str(tmp_path/'roles.sqlite'),'test',lambda t,a:{'sub':t},testing=True,serve_web=False,owner_google_subject='verified-owner-google-subject')
 AdminBase.metadata.create_all(app.state.engine)
 with TestClient(app,base_url='https://testserver')as c:
  def login(sub):
   b=c.post('/v1/auth/google',json={'id_token':sub}).json();return b['user_id'],{'Authorization':'Bearer '+b['session_token']}
  owner,a=login('verified-owner-google-subject');other,b=login('ordinary-google-subject')
  with Session(app.state.engine)as db:
   db.add_all([UserRole(user_id=owner,role='superadmin'),UserRole(user_id=other,role='superadmin')]);db.commit()
  assert c.get('/v1/admin/users',headers=a).status_code==200
  assert c.get('/v1/admin/users',headers=b).status_code==403
  assert c.get('/v1/me/account',headers=b).json()['roles']==['user']
  assert c.post('/v1/admin/users/'+owner+'/status',headers=b,json={'status':'blocked'}).status_code==403
