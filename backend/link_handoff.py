"""Two-device identity linking. Both credential holder and signed-in owner
must approve. No email matching, account merging, or copied identity tokens.
"""
import secrets
import threading
import time
import uuid
from fastapi import Depends, HTTPException
from pydantic import BaseModel,ConfigDict,Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from backend.telegram_auth import verify_telegram

class LinkTarget(BaseModel):
 model_config=ConfigDict(extra='forbid')
 provider:str=Field(pattern='^(google|telegram)$')
class LinkOffer(BaseModel):
 model_config=ConfigDict(extra='forbid')
 id_token:str|None=Field(default=None,max_length=12000)
 init_data:str|None=Field(default=None,max_length=16000)

class LinkRequests:
 def __init__(self):self.items={};self.lock=threading.Lock()
 def clean(self):
  now=time.monotonic();self.items={k:v for k,v in self.items.items() if v['deadline']>now}
 def create(self,owner,provider):
  with self.lock:
   self.clean()
   if len(self.items)>=128:raise HTTPException(429,'Bog‘lash so‘rovlari band; keyinroq urinib ko‘ring')
   for value in self.items.values():
    if value['owner']==owner and value['status'] in ('waiting','offered'):value['status']='cancelled'
   key=secrets.token_urlsafe(32)
   self.items[key]={'owner':owner,'provider':provider,'status':'waiting','deadline':time.monotonic()+300}
   return key
 def get(self,key,owner=None):
  with self.lock:
   self.clean();value=self.items.get(key)
   if value is None:raise HTTPException(410,'Bog‘lash muddati tugadi; yangidan boshlang')
   if owner is not None and value['owner']!=owner:raise HTTPException(404,'So‘rov topilmadi')
   return dict(value)
 def offer(self,key,subject,label):
  with self.lock:
   self.clean();value=self.items.get(key)
   if value is None:raise HTTPException(410,'Bog‘lash muddati tugadi')
   if value['status']!='waiting':raise HTTPException(409,'So‘rov allaqachon ishlatilgan')
   value.update(subject=subject,label=label,status='offered')
 def finish(self,key,status):
  with self.lock:
   if key in self.items:self.items[key]['status']=status
 def purge_owner(self,owner):
  with self.lock:self.items={k:v for k,v in self.items.items() if v['owner']!=owner}

def install_link_routes(app,db,auth,verifier,audience,telegram_token):
 from backend.app import User,Identity,record_audit
 store=LinkRequests();app.state.link_requests=store
 @app.post('/v1/auth/link/requests')
 def create(body:LinkTarget,who=Depends(auth)):
  key=store.create(who.user_id,body.provider)
  return {'request_id':key,'provider':body.provider,'expires_in':300}
 @app.get('/v1/auth/link/requests/{key}/offer')
 def describe(key:str):
  value=store.get(key)
  if value['status']!='waiting':raise HTTPException(409,'Bog‘lash so‘rovi faol emas')
  return {'provider':value['provider'],'expires_in':max(0,int(value['deadline']-time.monotonic()))}
 @app.post('/v1/auth/link/requests/{key}/offer')
 def offer(key:str,body:LinkOffer):
  value=store.get(key)
  try:
   if value['provider']=='google':
    if not audience or not body.id_token or body.init_data is not None:raise ValueError('Provider mismatch')
    claims=verifier(body.id_token,audience);subject=claims['sub'];label=claims.get('email') or claims.get('name') or 'Google hisob'
   else:
    if not telegram_token or not body.init_data or body.id_token is not None:raise ValueError('Provider mismatch')
    user=verify_telegram(body.init_data,telegram_token);subject=str(user['id']);label=' '.join(str(user.get(k,'')) for k in ('first_name','last_name')).strip() or 'Telegram hisob'
   if not isinstance(subject,str) or not 1<=len(subject)<=255:raise ValueError('Subject')
  except Exception:raise HTTPException(401,'Provayder tasdig‘i yaroqsiz; bog‘lashni yangilang') from None
  store.offer(key,subject,str(label)[:200]);return {'status':'offered'}
 @app.get('/v1/auth/link/requests/{key}')
 def status(key:str,who=Depends(auth)):
  value=store.get(key,who.user_id)
  return {'provider':value['provider'],'status':value['status'],'candidate_label':value.get('label'),'expires_in':max(0,int(value['deadline']-time.monotonic()))}
 @app.post('/v1/auth/link/requests/{key}/approve')
 def approve(key:str,who=Depends(auth),session=Depends(db)):
  value=store.get(key,who.user_id)
  if value['status']=='approved':return {'status':'approved','provider':value['provider']}
  if value['status']!='offered':raise HTTPException(409,'Avval boshqa qurilmada provayderni tasdiqlang')
  session.scalar(select(User).where(User.id==who.user_id).with_for_update())
  existing=session.scalar(select(Identity).where(Identity.provider==value['provider'],Identity.subject==value['subject']))
  if existing is not None and existing.user_id!=who.user_id:raise HTTPException(409,'Hisob boshqa akkauntga bog‘langan. Akkauntlar avtomatik birlashtirilmaydi.')
  if existing is None:
   session.add(Identity(id=str(uuid.uuid4()),user_id=who.user_id,provider=value['provider'],subject=value['subject'],linked_at=int(time.time())))
   record_audit(session,who.user_id,'link_'+value['provider'],'user',who.user_id)
   try:session.commit()
   except IntegrityError:
    session.rollback();raise HTTPException(409,'Hisob allaqachon bog‘langan; yangilang') from None
  store.finish(key,'approved');return {'status':'approved','provider':value['provider']}
 @app.delete('/v1/auth/link/requests/{key}')
 def cancel(key:str,who=Depends(auth)):
  value=store.get(key,who.user_id)
  if value['status']=='approved':return {'status':'approved'}
  store.finish(key,'cancelled');return {'status':'cancelled'}
