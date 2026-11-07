import hashlib,hmac,json,time
import pytest
from urllib.parse import urlencode,urlsplit
from sqlalchemy.orm import Session
from sqlalchemy import select
from backend.app import Identity
from backend.tests.test_release_features import system
from backend.telegram_handlers import reply_for_update


def owner(system,sub):
 c,e,login=system;return c,e,*login(sub)

def test_link_needs_both_sides_and_cannot_be_approved_by_other_user(system):
 c,e,uid,h=owner(system,'handoff-owner-fixture')
 request=c.post('/v1/auth/link/requests',headers=h,json={'provider':'google'}).json()['request_id']
 assert c.post(f'/v1/auth/link/requests/{request}/approve',headers=h).status_code==409
 assert c.post(f'/v1/auth/link/requests/{request}/offer',json={'id_token':'new-google-identity-fixture'}).status_code==200
 with Session(e) as s:assert s.scalar(select(Identity).where(Identity.subject=='new-google-identity-fixture')) is None
 other=c.post('/v1/auth/google',json={'id_token':'another-owner-fixture'}).json()
 oh={'Authorization':'Bearer '+other['session_token']}
 assert c.get(f'/v1/auth/link/requests/{request}',headers=oh).status_code==404
 assert c.post(f'/v1/auth/link/requests/{request}/approve',headers=oh).status_code==404
 assert c.post(f'/v1/auth/link/requests/{request}/approve',headers=h).status_code==200
 assert c.post(f'/v1/auth/link/requests/{request}/approve',headers=h).status_code==200
 with Session(e) as s:assert s.scalar(select(Identity).where(Identity.subject=='new-google-identity-fixture')).user_id==uid
 linked=c.post('/v1/auth/google',json={'id_token':'new-google-identity-fixture'}).json()
 assert linked['user_id']==uid


def test_link_does_not_merge_existing_accounts(system):
 c,e,uid,h=owner(system,'handoff-owner-fixture')
 existing=c.post('/v1/auth/google',json={'id_token':'already-owned-fixture'}).json()
 request=c.post('/v1/auth/link/requests',headers=h,json={'provider':'google'}).json()['request_id']
 assert c.post(f'/v1/auth/link/requests/{request}/offer',json={'id_token':'already-owned-fixture'}).status_code==200
 assert c.post(f'/v1/auth/link/requests/{request}/approve',headers=h).status_code==409
 with Session(e) as s:assert s.scalar(select(Identity).where(Identity.subject=='already-owned-fixture')).user_id==existing['user_id']


def test_link_expiry_cancel_and_wrong_provider_are_safe(system):
 c,e,uid,h=owner(system,'handoff-owner-fixture')
 request=c.post('/v1/auth/link/requests',headers=h,json={'provider':'google'}).json()['request_id']
 assert c.post(f'/v1/auth/link/requests/{request}/offer',json={'init_data':'not-google'}).status_code==401
 assert c.delete(f'/v1/auth/link/requests/{request}',headers=h).status_code==200
 assert c.post(f'/v1/auth/link/requests/{request}/offer',json={'id_token':'should-not-link-fixture'}).status_code==409
 c.app.state.link_requests.items[request]['deadline']=0
 assert c.get(f'/v1/auth/link/requests/{request}/offer').status_code==410
 assert c.post('/v1/auth/link/requests',json={'provider':'google'}).status_code==401


def test_bot_start_link_opens_only_service_route():
 key='a'*43
 p=reply_for_update({'message':{'chat':{'id':123,'type':'private'},'text':'/start link_'+key}},'https://app.test/')
 uri=p['reply_markup']['inline_keyboard'][0][0]['web_app']['url']
 assert urlsplit(uri).fragment=='/account-link/'+key
 assert urlsplit(uri).netloc=='app.test'
 assert 'CV' not in p['text']


def test_legacy_sync_does_not_erase_new_private_module_progress(system):
 c,e,uid,h=owner(system,'legacy-compat-owner-fixture')
 initial={'schemaVersion':1,'cv':{'about':'CV'},'moduleSyncConsent':True,'moduleStores':{'admission':{'schemaVersion':1,'drafts':{'essay':'Private fixture essay'}},'notiqlik':{'schemaVersion':1,'lessons':[1,2]}}}
 first=c.put('/v1/sync',headers=h,json={'base_revision':0,'mutation_id':'compat_mutation_00001','snapshot':initial})
 assert first.status_code==200
 legacy={'schemaVersion':1,'cv':{'about':'Updated CV'},'completed':['lesson-source']}
 request={'base_revision':1,'mutation_id':'compat_mutation_00002','snapshot':legacy}
 assert c.put('/v1/sync',headers=h,json=request).status_code==200
 assert c.put('/v1/sync',headers=h,json=request).status_code==200
 stored=c.get('/v1/sync',headers=h).json()
 assert stored['snapshot']['moduleStores']==initial['moduleStores']
 assert stored['snapshot']['cv']['about']=='Updated CV'
 other=c.post('/v1/auth/google',json={'id_token':'legacy-other-user-fixture'}).json()
 assert c.get('/v1/sync',headers={'Authorization':'Bearer '+other['session_token']}).json()['snapshot'] is None
 assert c.put('/v1/sync',headers=h,json={**request,'mutation_id':'compat_conflict_00003','snapshot':initial}).status_code==409
 assert c.get('/v1/sync',headers=h).json()['revision']==2
