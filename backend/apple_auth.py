"""Optional native Apple identity flow. Disabled until owner configures Apple.
Secrets are server-only; refresh tokens are authenticated-encrypted at rest.
"""
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import threading
import time
from dataclasses import dataclass
import jwt
import requests
from cryptography.fernet import Fernet
from fastapi import Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import BigInteger, String, ForeignKey, select, delete, inspect
from backend.app import Identity
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

class AppleBase(DeclarativeBase):pass
class AppleCredential(AppleBase):
    __tablename__='apple_credentials'
    identity_id:Mapped[str]=mapped_column(String(36),ForeignKey(Identity.id,ondelete='CASCADE'),primary_key=True)
    encrypted_refresh:Mapped[str]=mapped_column(String(8192))
    client_id:Mapped[str]=mapped_column(String(255))
    checked_at:Mapped[int]=mapped_column(BigInteger)

@dataclass(frozen=True)
class AppleSettings:
    client_id:str
    team_id:str
    key_id:str
    private_key_file:str
    encryption_key:str
    @classmethod
    def environment(cls):
        if os.environ.get('APPLE_ENABLED','0')!='1':return None
        values=[os.environ.get(k,'') for k in ('APPLE_CLIENT_ID','APPLE_TEAM_ID','APPLE_KEY_ID','APPLE_PRIVATE_KEY_FILE','APPLE_TOKEN_ENCRYPTION_KEY')]
        if not all(values) or not Path(values[3]).is_file():raise ValueError('Complete server-only Apple configuration required')
        Fernet(values[4].encode())
        return cls(*values)

class AppleInput(BaseModel):
    model_config=ConfigDict(extra='forbid')
    challenge_id:str=Field(min_length=32,max_length=100)
    state:str=Field(min_length=32,max_length=100)
    id_token:str=Field(min_length=10,max_length=12000)
    authorization_code:str=Field(min_length=10,max_length=2048)

class Challenges:
    def __init__(self):self.items={};self.lock=threading.Lock()
    def issue(self):
        with self.lock:
            now=time.monotonic();self.items={k:v for k,v in self.items.items() if v[0]>now}
            if len(self.items)>=128:raise HTTPException(429,'Qayta urinib ko‘ring')
            key=secrets.token_urlsafe(32);state=secrets.token_urlsafe(32);nonce=secrets.token_urlsafe(32)
            self.items[key]=(now+300,state,hashlib.sha256(nonce.encode()).hexdigest())
            return {'challenge_id':key,'state':state,'nonce_hash':self.items[key][2]}
    def take(self,key,state):
        with self.lock:
            entry=self.items.get(key)
            if not entry or entry[0]<time.monotonic() or not hmac.compare_digest(entry[1],state):raise HTTPException(401,'Apple kirish urinishini yangilang')
            del self.items[key]
            return entry[2]

class AppleGateway:
    def __init__(self,settings):
        self.settings=settings
        self.keys=jwt.PyJWKClient('https://appleid.apple.com/auth/keys',cache_jwk_set=True,lifespan=3600,timeout=5)
        self.fernet=Fernet(settings.encryption_key.encode())
    def verify(self,token,nonce=None):
        key=self.keys.get_signing_key_from_jwt(token).key
        required=['sub','iss','aud','exp','iat']+(['nonce'] if nonce else [])
        claims=jwt.decode(token,key,algorithms=['RS256'],audience=self.settings.client_id,issuer='https://appleid.apple.com',options={'require':required},leeway=15)
        if not isinstance(claims.get('sub'),str) or not 1<=len(claims['sub'])<=255:raise ValueError('Apple subject')
        if nonce and (not isinstance(claims['nonce'],str) or not hmac.compare_digest(claims['nonce'],nonce)):raise ValueError('Apple nonce')
        return claims
    def client_secret(self):
        now=int(time.time());s=self.settings
        return jwt.encode({'iss':s.team_id,'iat':now,'exp':now+300,'aud':'https://appleid.apple.com','sub':s.client_id},Path(s.private_key_file).read_bytes(),algorithm='ES256',headers={'kid':s.key_id})
    def post(self,path,data):
        # Only fixed Apple endpoints, no caller-controlled URL or redirect.
        if path not in ('token','revoke'):raise ValueError('Apple endpoint')
        with requests.Session() as client:
            client.trust_env=False
            with client.post('https://appleid.apple.com/auth/'+path,data={'client_id':self.settings.client_id,'client_secret':self.client_secret(),**data},timeout=(2,5),allow_redirects=False,stream=True) as res:
                if res.status_code!=200:raise ValueError('Apple authorization unavailable')
                content=bytearray()
                for chunk in res.iter_content(1024):
                    content.extend(chunk)
                    if len(content)>65536:raise ValueError('Apple response limit')
                return json.loads(content or b'{}')
    def exchange(self,code,nonce,subject):
        result=self.post('token',{'grant_type':'authorization_code','code':code})
        claims=self.verify(result['id_token'],nonce)
        if claims['sub']!=subject or not isinstance(result.get('refresh_token'),str):raise ValueError('Apple authorization mismatch')
        return self.fernet.encrypt(result['refresh_token'].encode()).decode()
    def revoke(self,encrypted):
        refresh=self.fernet.decrypt(encrypted.encode()).decode()
        self.post('revoke',{'token':refresh,'token_type_hint':'refresh_token'})


def install_apple_routes(app,db,auth,identity_user,issue_session,*,testing=False,gateway=None):
    from backend.app import Identity,record_audit
    settings=AppleSettings.environment()
    if gateway is not None and not testing:raise ValueError('Apple test injection is forbidden')
    gateway=gateway or (AppleGateway(settings) if settings else None)
    challenges=Challenges()
    app.state.apple_gateway=gateway
    def configured(session):
        if gateway is None or 'apple_credentials' not in inspect(session.bind).get_table_names():raise HTTPException(503,'Apple kirishi hali sozlanmagan')
    @app.post('/v1/auth/apple/challenge')
    def challenge(session=Depends(db)):
        configured(session);return challenges.issue()
    def credential(body,session):
        configured(session);nonce=challenges.take(body.challenge_id,body.state)
        try:
            claims=gateway.verify(body.id_token,nonce)
            encrypted=gateway.exchange(body.authorization_code,nonce,claims['sub'])
            return claims,encrypted
        except Exception:raise HTTPException(401,'Apple tasdig‘i yaroqsiz yoki aloqa uzilgan; qayta urinib ko‘ring') from None
    def save_token(session,uid,claims,encrypted):
        identity=session.scalar(select(Identity).where(Identity.provider=='apple',Identity.subject==claims['sub'],Identity.user_id==uid))
        existing=session.get(AppleCredential,identity.id)
        if existing is None:session.add(AppleCredential(identity_id=identity.id,encrypted_refresh=encrypted,client_id=gateway.settings.client_id,checked_at=int(time.time())))
        else:existing.encrypted_refresh=encrypted;existing.checked_at=int(time.time())
    @app.post('/v1/auth/apple')
    def login(body:AppleInput,session=Depends(db)):
        claims,encrypted=credential(body,session)
        uid=identity_user(session,'apple',claims['sub']);save_token(session,uid,claims,encrypted)
        return {**issue_session(session,uid,1),'apple_subject':claims['sub']}
    @app.post('/v1/auth/link/apple')
    def link(body:AppleInput,who=Depends(auth),session=Depends(db)):
        import uuid
        from backend.app import User
        session.scalar(select(User).where(User.id==who.user_id).with_for_update())
        claims,encrypted=credential(body,session)
        found=session.scalar(select(Identity).where(Identity.provider=='apple',Identity.subject==claims['sub']))
        if found is not None and found.user_id!=who.user_id:raise HTTPException(409,'Apple hisobi boshqa akkauntga bog‘langan')
        if found is None:
            session.add(Identity(id=str(uuid.uuid4()),user_id=who.user_id,provider='apple',subject=claims['sub'],linked_at=int(time.time())));session.flush()
        save_token(session,who.user_id,claims,encrypted);record_audit(session,who.user_id,'link_apple','user',who.user_id);session.commit()
        return {'status':'linked','provider':'apple'}
    def revoke_user(session,uid):
        identities=list(session.scalars(select(Identity).where(Identity.user_id==uid,Identity.provider=='apple')))
        if not identities:return False
        # Apple TN3194: provider outage must not block deletion of personal data.
        # Return a manual revocation notice without retaining token/user data.
        has_table='apple_credentials' in inspect(session.bind).get_table_names()
        manual=False
        for identity in identities:
            saved=session.get(AppleCredential,identity.id) if has_table else None
            if saved is None or gateway is None:manual=True
            else:
                try:gateway.revoke(saved.encrypted_refresh)
                except Exception:manual=True
            if saved is not None:session.delete(saved)
        return manual
    app.state.revoke_apple_user=revoke_user
