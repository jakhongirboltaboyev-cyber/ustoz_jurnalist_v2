import socket
import pytest
from backend.release_features import validate_news
from backend.news_preview import preview_url
from backend.tests.test_release_features import system
from backend.admin_models import UserRole
from sqlalchemy.orm import Session

@pytest.mark.parametrize('url',['http://127.0.0.1/a','https://127.0.0.1/a','https://[::1]/a','https://youtube.com.evil.test/a','https://user:password@youtube.com/a','https://localhost/a'])
def test_preview_rejects_internal_and_spoofed_urls(url):
 with pytest.raises(ValueError):preview_url(url)

def test_instagram_manual_path_never_fetches(monkeypatch):
 monkeypatch.setattr('socket.getaddrinfo',lambda *a,**kw: (_ for _ in ()).throw(AssertionError('No DNS needed')))
 p=preview_url('https://www.instagram.com/reel/real-post/')
 assert p['manual_required'] and not p['image_url']

def test_youtube_private_resolution_is_not_requested(monkeypatch):
 monkeypatch.setattr('socket.getaddrinfo',lambda *a,**kw:[(socket.AF_INET,socket.SOCK_STREAM,6,'',('127.0.0.1',443))])
 assert preview_url('https://youtu.be/video-id')['manual_required']

def test_admin_news_order_home_archive_and_permissions(system):
 c,e,login=system
 uid,h=login('delivery-editor-subject')
 data={'title':'Mahalliy fixture','summary':'Faqat test','source_url':'https://youtu.be/test-id','target_url':'https://youtu.be/test-id','image_url':'','priority':80,'show_on_home':False}
 assert c.post('/v1/admin/news/preview',headers=h,json={'url':'https://t.me/ustozjurnalist/1'}).status_code==403
 assert c.put('/v1/admin/content/news:private-fixture',headers=h,json={'status':'published','payload':data}).status_code==403
 with Session(e) as s:s.add(UserRole(user_id=uid,role='admin'));s.commit()
 assert c.post('/v1/admin/news/preview',headers=h,json={'url':'https://t.me/ustozjurnalist/1'}).status_code==200
 assert c.put('/v1/admin/content/news:private-fixture',headers=h,json={'status':'draft','payload':data}).status_code==200
 assert c.get('/v1/news').json()['items']==[]
 assert c.put('/v1/admin/content/news:private-fixture',headers=h,json={'status':'published','payload':data}).status_code==200
 assert c.get('/v1/news').json()['items'][0]['platform']=='YouTube'
 assert c.get('/v1/news?home=true').json()['items']==[]
 assert c.put('/v1/admin/content/news:other-fixture',headers=h,json={'status':'published','payload':{**data,'priority':90,'show_on_home':True}}).status_code==200
 assert c.get('/v1/news').json()['items'][0]['id']=='news:other-fixture'
 assert len(c.get('/v1/news?home=true').json()['items'])==1
 assert c.put('/v1/admin/content/news:other-fixture',headers=h,json={'status':'archived','payload':data}).status_code==200
 assert c.get('/v1/news?home=true').json()['items']==[]

@pytest.mark.parametrize('bad',[{'priority':-1},{'priority':101},{'priority':True},{'show_on_home':'yes'}])
def test_news_payload_flags_are_strict(bad):
 with pytest.raises(ValueError):validate_news({'title':'Test','source_url':'https://t.me/ustozjurnalist/1',**bad})


@pytest.mark.parametrize('status,length,chunks',[(302,'0',[]),(200,'65537',[]),(200,'0',[b'x'*65537])])
def test_preview_rejects_redirects_and_oversized_payloads(monkeypatch,status,length,chunks):
 from types import SimpleNamespace
 monkeypatch.setattr('socket.getaddrinfo',lambda *a,**k:[(socket.AF_INET,socket.SOCK_STREAM,6,'',('142.250.1.1',443))])
 class Response:
  status_code=status
  headers={'content-type':'application/json','content-length':length}
  def __enter__(self):return self
  def __exit__(self,*a):pass
  def iter_content(self,size):return iter(chunks)
 class Client:
  def __enter__(self):return self
  def __exit__(self,*a):pass
  def get(self,url,**kwargs):
   assert url.startswith('https://www.youtube.com/oembed?')
   assert kwargs['allow_redirects'] is False and kwargs['timeout']==(2,4)
   assert self.trust_env is False
   return Response()
 monkeypatch.setattr('backend.news_preview.requests.Session',Client)
 assert preview_url('https://youtu.be/test-only')['manual_required']

def test_preview_timeout_is_a_manual_fallback_without_echo(monkeypatch):
 import requests
 monkeypatch.setattr('socket.getaddrinfo',lambda *a,**k: (_ for _ in ()).throw(requests.Timeout('Private fixture detail')))
 result=preview_url('https://youtu.be/test-only')
 assert result['manual_required'] and 'Private fixture detail' not in str(result)
