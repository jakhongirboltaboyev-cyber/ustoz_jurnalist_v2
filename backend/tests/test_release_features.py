import base64
import time
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from backend.app import Base,create_app
from backend.admin_models import AdminBase,UserRole
from backend.community_models import ChatMessage
from backend.telegram_news import parse_preview
from backend.release_features import validate_news

@pytest.fixture
def system(tmp_path,monkeypatch):
    monkeypatch.setattr('backend.telegram_news.channel_cards',lambda:[])
    url='sqlite:///'+str(tmp_path/'release_test.db');engine=create_engine(url);Base.metadata.create_all(engine);AdminBase.metadata.create_all(engine)
    app=create_app(url,'aud',lambda token,aud:{'sub':token},testing=True,bootstrap=False,serve_web=False)
    with TestClient(app,base_url='https://testserver') as client:
        def login(sub):
            r=client.post('/v1/auth/google',json={'id_token':sub});assert r.status_code==200
            body=r.json();return body['user_id'],{'Authorization':'Bearer '+body['session_token']}
        yield client,engine,login
    engine.dispose()

def test_guest_rejected_and_chat_idempotent(system):
    c,e,login=system
    assert c.get('/v1/community/messages').status_code==401
    uid,h=login('real-test-sub-111');body={'body':'Assalomu alaykum','client_id':'mutation_00000000001'}
    assert c.post('/v1/community/messages',headers=h,json=body).status_code==200
    assert c.post('/v1/community/messages',headers=h,json=body).json()['duplicate']
    assert len(c.get('/v1/community/messages',headers=h).json()['items'])==1
    assert c.post('/v1/community/messages',headers=h,json={**body,'client_id':'mutation_00000000002'}).status_code==429
    assert c.post('/v1/community/messages',headers=h,json={**body,'body':'https://evil.example','client_id':'mutation_00000000003'}).status_code==422

def test_block_report_moderation_and_delete(system):
    c,e,login=system;u1,h1=login('real-test-user-111');u2,h2=login('real-test-user-222')
    mid=c.post('/v1/community/messages',headers=h1,json={'body':'Jurnalistika haqida suhbat','client_id':'mutation_chat_00001'}).json()['id']
    assert c.post(f'/v1/community/messages/{mid}/report',headers=h2,json={'reason':'Tekshirish so‘rovi'}).status_code==200
    assert c.get('/v1/admin/community/reports',headers=h2).status_code==403
    with Session(e) as s:s.add(UserRole(user_id=u2,role='admin'));s.commit()
    assert c.get('/v1/admin/community/reports',headers=h2).json()['items'][0]['message_id']==mid
    assert c.post('/v1/community/block/'+u1,headers=h2).status_code==200
    assert c.get('/v1/community/messages',headers=h2).json()['items']==[]
    assert c.delete(f'/v1/admin/community/messages/{mid}',headers=h2).status_code==200
    assert c.get('/v1/community/messages',headers=h1).json()['items']==[]
    assert c.delete('/v1/me',headers=h1).status_code==204
    assert c.get('/v1/community/messages',headers=h1).status_code==401

def test_news_publication_and_urls(system):
    c,e,login=system;uid,h=login('real-editor-sub-111')
    payload={'title':'Yangi xabar','summary':'Kanal yangiligi','source_url':'https://t.me/ustozjurnalist/100','target_url':'https://www.instagram.com/p/abc/','image_url':'https://cdn.example.com/a.jpg'}
    assert c.put('/v1/admin/content/news:test',headers=h,json={'status':'published','payload':payload}).status_code==403
    with Session(e) as s:s.add(UserRole(user_id=uid,role='admin'));s.commit()
    assert c.put('/v1/admin/content/news:test',headers=h,json={'status':'draft','payload':payload}).status_code==200
    assert c.get('/v1/news').json()['items']==[]
    assert c.put('/v1/admin/content/news:test',headers=h,json={'status':'published','payload':payload}).status_code==200
    assert c.get('/v1/news').json()['items'][0]['target_url']==payload['target_url']
    assert c.put('/v1/admin/content/news:test',headers=h,json={'status':'published','payload':{**payload,'target_url':'javascript:alert(1)'}}).status_code==422
    assert c.put('/v1/admin/content/news:test',headers=h,json={'status':'archived','payload':payload}).status_code==200
    assert c.get('/v1/news').json()['items']==[]

def test_telegram_preview_source_and_instagram():
    cards=parse_preview('<div class="tgme_widget_message" data-post="ustozjurnalist/42"><div class="tgme_widget_message_text">Haqiqiy xabar <a href="https://instagram.com/p/abc/">Video</a></div><a class="tgme_widget_message_photo_wrap" style="background-image:url(\'https://cdn.example.com/a.jpg\')"></a><time datetime="2026-11-07T10:00:00+00:00"></time></div>')
    assert cards[0]['source_url']=='https://t.me/ustozjurnalist/42'
    assert cards[0]['target_url']=='https://instagram.com/p/abc/'
    assert cards[0]['image_url']=='https://cdn.example.com/a.jpg'

def test_pdf_delivery_auth_expiry_no_disk(system):
    c,e,login=system;uid,h=login('real-cv-sub-111')
    data={'pdf_base64':base64.b64encode(b'%PDF-1.7\ncontent\n%%EOF').decode()}
    assert c.post('/v1/cv/downloads',json=data).status_code==401
    assert c.post('/v1/cv/downloads',headers=h,json={'pdf_base64':'not_valid_base64_xxxxx'}).status_code==422
    result=c.post('/v1/cv/downloads',headers=h,json=data);assert result.status_code==200
    path=result.json()['path'];response=c.get(path)
    assert response.content.startswith(b'%PDF-') and response.headers['cache-control']=='no-store'
    key=path.rsplit('/',1)[-1];store=c.app.state.pdf_store
    deadline,owner,pdf=store.files[key];store.files[key]=(time.monotonic()-1,owner,pdf)
    assert c.get(path).status_code==404


def test_chat_history_pagination_and_invalid_cursors(system):
    c,e,login=system
    uid,h=login('history-test-subject-111')
    with Session(e) as s:
        for i in range(90):
            s.add(ChatMessage(user_id=uid,client_id=f'history_fixture_{i:04d}',
                              body=f'Sinov xabari {i}',created_at=1700000000+i,deleted=False))
        s.commit()
    newest=c.get('/v1/community/messages?limit=40',headers=h).json()['items']
    assert len(newest)==40
    older=c.get(f"/v1/community/messages?before={newest[0]['id']}&limit=40",headers=h).json()['items']
    assert len(older)==40
    assert older[-1]['id']<newest[0]['id']
    assert len({x['id'] for x in newest+older})==80
    assert c.get('/v1/community/messages?before=2&after=1',headers=h).status_code==422
    assert c.get('/v1/community/messages?before=-1',headers=h).status_code==422
    assert c.get('/v1/community/messages?limit=51',headers=h).status_code==422


@pytest.mark.parametrize('body',['PORNO!','(fuck)','порно.','po\u200brno'])
def test_chat_basic_filter_handles_punctuation_case_and_zero_width(system,body):
    c,e,login=system
    uid,h=login('filter-test-subject-111')
    assert c.post('/v1/community/messages',headers=h,json={
        'body':body,'client_id':'filter_fixture_mutation_001'}).status_code==422
