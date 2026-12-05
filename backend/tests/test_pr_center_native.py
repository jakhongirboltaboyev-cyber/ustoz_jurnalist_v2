"""Real existing account dependency + synthetic PR services, isolated databases."""
import os,sys,json,hashlib,base64
from pathlib import Path
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from backend.app import create_app
PR=Path(os.environ.get('PR_AI_SOURCE','/Users/macbookpro/.gemini/antigravity/scratch/pr-ai'))
sys.path.insert(0,str(PR))
@pytest.fixture
def client(tmp_path):
 app=create_app('sqlite:///'+str(tmp_path/'accounts.sqlite'),'test-aud',lambda t,a:{'sub':t,'aud':a},testing=True,serve_web=False,pr_center_root=tmp_path/'pr')
 with TestClient(app,base_url='https://testserver')as c:yield c

def login(c,name='synthetic-native-account'):
 r=c.post('/v1/auth/google',json={'id_token':name});assert r.status_code==200;return {'Authorization':'Bearer '+r.json()['session_token']}
def action(c,h,op,data=None):return c.post('/v1/pr-center/action',headers=h,json={'operation':op,'data':data or {}})
def upload(c,h,path):
 raw=path.read_bytes();begin=action(c,h,'files.begin',{'kind':'document'if path.suffix=='.txt'else'media','filename':path.name,'size':len(raw),'sha256':hashlib.sha256(raw).hexdigest()}).json();id=begin['upload_id'];b=base64.b64encode(raw).decode();assert action(c,h,'files.chunk',{'id':id,'offset':0,'content':b}).status_code==200;assert action(c,h,'files.chunk',{'id':id,'offset':0,'content':b}).status_code==200;r=action(c,h,'files.finish',{'id':id});assert r.status_code==200,r.text;assert r.json()==action(c,h,'files.finish',{'id':id}).json();return r.json()
def test_requires_existing_account(client):assert action(client,{},'status').status_code==401
def test_reuses_existing_user_and_no_second_registration(client):
 h=login(client);a=action(client,h,'status').json();me=client.get('/v1/me',headers=h).json();assert a['user']==me['user_id'];assert a['synthetic'];assert a['single_database'];assert not a['live_platforms']
def test_user_and_workspace_isolation(client):
 h=login(client,'synthetic-one-account');other=login(client,'synthetic-two-account');action(client,h,'work.add',{'description':'Tadbir yoritildi.','command_key':'one'});assert action(client,other,'work.view').json()['events']==[];assert action(client,h,'status').json()['org']!=action(client,other,'status').json()['org']
def test_cannot_claim_org_from_body(client):assert action(client,login(client),'monitor.summary',{'org':'other'}).status_code==422
def test_logout_revokes_pr_access(client):
 h=login(client);client.post('/v1/auth/logout',headers=h);assert action(client,h,'status').status_code==401
def test_changed_chunk_rejected(client):
 h=login(client);r=action(client,h,'files.begin',{'kind':'document','filename':'a.txt','size':3,'sha256':hashlib.sha256(b'abc').hexdigest()});id=r.json()['upload_id'];assert action(client,h,'files.chunk',{'id':id,'offset':0,'content':base64.b64encode(b'abc').decode()}).status_code==200;assert action(client,h,'files.chunk',{'id':id,'offset':0,'content':base64.b64encode(b'bad').decode()}).status_code==409
def test_file_upload_owned(client):
 h=login(client);other=login(client,'synthetic-other-account');r=action(client,h,'files.begin',{'kind':'document','filename':'a.txt','size':3,'sha256':hashlib.sha256(b'abc').hexdigest()});assert action(client,other,'files.finish',{'id':r.json()['upload_id']}).status_code==403
def test_full_authenticated_workday(client,tmp_path):
 h=login(client);summary=action(client,h,'monitor.summary').json();assert len(summary['platforms'])==3
 image=upload(client,h,PR/'evaluation/publishing/fixtures/synthetic.jpg');accounts=action(client,h,'publish.accounts').json()['items'];p=action(client,h,'publish.preview',{'source_text':'bugungi yaxshi axborot','profile':'new_latin','account_ids':[a['id']for a in accounts],'asset_ids':[image['id']]}).json();d={'preview_id':p['preview_id'],'approved_text':p['final_text'],'client_key':'post-one','human_confirmed':True};m=action(client,h,'publish.submit',d).json();assert m==action(client,h,'publish.submit',d).json();assert all(j['state']=='published'for j in m['jobs'])
 assert action(client,h,'monitor.post',{'platform':'facebook'}).json()['post']['body']==p['final_text']
 # Ingest only fake comments at the fixture boundary; all human actions use API.
 manager=client.app.state.pr_native;uid=action(client,h,'status').json()['user'];center=manager.center(SimpleNamespace(user_id=uid));pub=next(j['id']for j in m['jobs']if j['platform']=='facebook')
 with center.publish_store.open()as db:
  c1=db.ingest_comment(pub,'synthetic-c1','Juda yaxşi iş!');c2=db.ingest_comment(pub,'synthetic-c2','Juda yaxşi iş!')
 assert action(client,h,'comments.label',{'platform':'facebook','comment_id':c1,'label':'praise','revision':0,'command_key':'label'}).status_code==200;recommend=action(client,h,'memory.recommend',{'comment_id':c2}).json();assert recommend['suggested_label']=='praise';assert not recommend['human_confirmed']
 case=json.loads((PR/'evaluation/press_room/cases.json').read_text())[0];doc=tmp_path/'regulation.txt';doc.write_text(case['regulation']);up=upload(client,h,doc);r=action(client,h,'press.prepare',{'document_id':up['document_id'],'participants':case['participants'],'additional':'','phase':'before','client_key':'release-one'}).json();assert action(client,h,'press.approve',{'id':r['run_id'],'version':r['current']['id'],'text_hash':r['current']['text_hash'],'human_confirmed':True}).status_code==200
 day=center.reports.today();plan={'version':1,'direction':'organization','period':'daily','anchor':day,'timezone':'Asia/Tashkent','tasks':[{'date':day,'time':'00:01','topic':'Alohida uchrashuv','type':'Amaliy ish'},{'date':day,'time':'00:02','topic':'Bajarilmagan vazifa','type':'Video'}]};p=action(client,h,'plan.preview',{'raw':json.dumps(plan)}).json();action(client,h,'plan.confirm',{'id':p['preview_id'],'confirmed':True});tasks=action(client,h,'plan.tasks').json()['items']
 for t,status in zip(tasks,['done','not_done']):assert action(client,h,'plan.decide',{'id':t['id'],'status':status,'revision':0,'command_key':status}).status_code==200
 report=action(client,h,'work.prepare',{'period':'daily','anchor':day}).json();assert len(report['events'])==5;assert report['metrics']['materials_with_success_in_period']==1;assert report['metrics']['successful_platform_publications']==3;assert report['metrics']['completed_tasks']==1;assert report['metrics']['approved_press_releases']==1;assert 'Bajarilmagan vazifa'not in report['text']
def test_feature_disabled_by_default(tmp_path):
 app=create_app('sqlite:///'+str(tmp_path/'none.sqlite'),'a',lambda t,a:{'sub':t},testing=True,serve_web=False)
 with TestClient(app,base_url='https://testserver')as c:assert c.post('/v1/pr-center/action',json={}).status_code==404
