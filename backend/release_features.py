"""Published link cards and authenticated text community; no remote media storage."""
import re
import time
import unicodedata
from urllib.parse import urlsplit
from fastapi import Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select, delete
from backend.admin_models import AdminContent
from backend.community_models import ChatMessage, ChatBlock, ChatReport

class MessageInput(BaseModel):
    model_config = ConfigDict(extra='forbid')
    body: str = Field(min_length=1, max_length=1500)
    client_id: str = Field(min_length=16, max_length=64, pattern=r'^[a-zA-Z0-9_-]+$')
class PreviewInput(BaseModel):
    model_config = ConfigDict(extra='forbid')
    url: str = Field(min_length=10,max_length=2048)

class ReportInput(BaseModel):
    reason: str = Field(min_length=1, max_length=300)


def public_url(value, *, image=False):
    if not isinstance(value, str) or len(value)>2048:
        raise ValueError('Invalid link')
    p=urlsplit(value)
    # Images/targets are client-loaded only; server never fetches an admin URL.
    if p.scheme!='https' or not p.hostname or p.username or p.password or p.port not in (None,443):
        raise ValueError('HTTPS link required')
    host=p.hostname.lower()
    if host=='localhost' or host.endswith(('.local','.internal')) or ':' in host or re.fullmatch(r'[\d.]+',host):
        raise ValueError('Public hostname required')
    if not image and not any(host==h or host.endswith('.'+h) for h in ('t.me','instagram.com','youtube.com','youtu.be')):
        raise ValueError('Supported social link required')
    return value


def validate_news(payload):
    if not isinstance(payload,dict) or set(payload)-{'title','summary','source_url','target_url','image_url','published_at','priority','show_on_home'}:
        raise ValueError('News schema')
    if not isinstance(payload.get('title'),str) or not 1<=len(payload['title'].strip())<=200:
        raise ValueError('Title required')
    if not isinstance(payload.get('summary',''),str) or len(payload.get('summary',''))>600:
        raise ValueError('Summary too long')
    public_url(payload.get('source_url'))
    public_url(payload.get('target_url') or payload['source_url'])
    if payload.get('image_url'):public_url(payload['image_url'],image=True)
    if type(payload.get('priority',0)) is not int or not 0<=payload.get('priority',0)<=100:
        raise ValueError('Priority must be 0..100')
    if type(payload.get('show_on_home',True)) is not bool:
        raise ValueError('Home flag must be boolean')
    if payload.get('published_at') is not None and type(payload['published_at']) is not int:
        raise ValueError('Timestamp must be integer')


def install_release_routes(app, db, auth, require_role):
    from backend.app import User, Identity, Profile, record_audit, lock_active_user

    @app.post('/v1/admin/news/preview')
    def preview(body:PreviewInput,who=Depends(require_role('editor'))):
        from backend.news_preview import preview_url
        try:return preview_url(body.url)
        except ValueError:raise HTTPException(422,'Instagram, YouTube yoki Telegram HTTPS havolasi kerak') from None

    @app.get('/v1/news')
    def news(home:bool=False,session=Depends(db)):
        from backend.news_preview import platform_for
        rows=session.scalars(select(AdminContent).where(AdminContent.content_key.like('news:%')).order_by(AdminContent.updated_at.desc()).limit(1000)).all()
        items=[]
        for card in rows:
            if card.status!='published':continue
            try:validate_news(card.payload)
            except ValueError:continue
            p=card.payload
            if home and not p.get('show_on_home',True):continue
            target=p.get('target_url') or p['source_url']
            items.append({'id':card.content_key,**p,'target_url':target,'platform':platform_for(target),'priority':p.get('priority',0),'published_at':p.get('published_at') or card.updated_at})
        items.sort(key=lambda c:(c.get('priority',0),c.get('published_at',0)),reverse=True)
        # Preserve actual pre-existing channel materials only as a fallback when
        # no administrator-managed publication exists. No live page scraping.
        if not rows:
            import json
            from pathlib import Path
            path=Path(__file__).resolve().parents[1]/'assets/news/channel.json'
            if path.is_file():items=json.loads(path.read_text()).get('items',[])[:30]
        return {'items':items[:30],'source':'administrator' if rows else 'channel_snapshot'}

    def verified(who,session):
        if session.scalar(select(Identity.id).where(Identity.user_id==who.user_id).limit(1)) is None:
            raise HTTPException(403,'Tasdiqlangan akkaunt talab qilinadi')
        return who

    @app.get('/v1/community/messages')
    def messages(after:int=0,before:int=0,limit:int=40,who=Depends(auth),session=Depends(db)):
        verified(who,session)
        if after<0 or before<0 or (after and before) or not 1<=limit<=50:raise HTTPException(422,'Cursor/limit')
        blocked=select(ChatBlock.blocked_id).where(ChatBlock.user_id==who.user_id)
        q=select(ChatMessage).join(User,User.id==ChatMessage.user_id).where(ChatMessage.deleted==False,User.status=='active',~ChatMessage.user_id.in_(blocked))
        if after:q=q.where(ChatMessage.id>after).order_by(ChatMessage.id)
        else:
            if before:q=q.where(ChatMessage.id<before)
            q=q.order_by(ChatMessage.id.desc())
        rows=list(session.scalars(q.limit(limit)))
        if not after:rows.reverse()
        return {'items':[{'id':r.id,'user_id':r.user_id,'nickname':(session.get(Profile,r.user_id).nickname if session.get(Profile,r.user_id) else None) or 'Ishtirokchi','body':r.body,'created_at':r.created_at,'avatar':(session.get(Profile,r.user_id).avatar if session.get(Profile,r.user_id) else None)} for r in rows],'cursor':max([r.id for r in rows],default=after)}

    @app.post('/v1/community/messages')
    def send(body:MessageInput,who=Depends(auth),session=Depends(db)):
        verified(who,session)
        # Lock the sender row so simultaneous sends cannot bypass the throttle.
        lock_active_user(session,who.user_id)
        existing=session.scalar(select(ChatMessage).where(ChatMessage.user_id==who.user_id,ChatMessage.client_id==body.client_id))
        if existing:return {'id':existing.id,'duplicate':True}
        text=unicodedata.normalize('NFC',body.body.strip())
        if not text or any(unicodedata.category(c)=='Cc' and c not in '\n\t' for c in text):raise HTTPException(422,'Xabar matni yaroqsiz')
        if re.search(r'https?://|www\.|t\.me/|@[a-zA-Z0-9_]{4,}',text,re.I):raise HTTPException(422,'Chatda tashqi havola va reklama yuborilmaydi')
        # Starter moderation filter complements, not replaces, report/block/admin tools.
        screen=''.join(c for c in unicodedata.normalize('NFKC',text).casefold() if unicodedata.category(c)!='Cf')
        if {'porn','porno','fuck','порно','порнография'}.intersection(re.findall(r'[^\W_]+',screen,flags=re.UNICODE)):raise HTTPException(422,'Xabar hamjamiyat qoidalariga mos emas')
        last=session.scalar(select(ChatMessage.created_at).where(ChatMessage.user_id==who.user_id).order_by(ChatMessage.id.desc()).limit(1))
        now=int(time.time())
        if last is not None and now-last<5:raise HTTPException(429,'Xabarlar orasida 5 soniya kuting')
        row=ChatMessage(user_id=who.user_id,client_id=body.client_id,body=text,created_at=now,deleted=False);session.add(row);session.commit();return {'id':row.id,'duplicate':False}

    @app.post('/v1/community/messages/{message_id}/report')
    def report(message_id:int,body:ReportInput,who=Depends(auth),session=Depends(db)):
        verified(who,session)
        if session.get(ChatMessage,message_id) is None:raise HTTPException(404,'Xabar topilmadi')
        row=session.get(ChatReport,(who.user_id,message_id))
        if row is None:session.add(ChatReport(user_id=who.user_id,message_id=message_id,reason=body.reason.strip(),created_at=int(time.time())))
        session.commit();return {'ok':True}

    @app.post('/v1/community/block/{user_id}')
    def block(user_id:str,who=Depends(auth),session=Depends(db)):
        verified(who,session)
        if user_id==who.user_id or session.get(User,user_id) is None:raise HTTPException(400,'Foydalanuvchi yaroqsiz')
        if session.get(ChatBlock,(who.user_id,user_id)) is None:session.add(ChatBlock(user_id=who.user_id,blocked_id=user_id))
        session.commit();return {'ok':True}

    @app.get('/v1/admin/community/reports')
    def reports(who=Depends(require_role('admin')),session=Depends(db)):
        rows=session.scalars(select(ChatReport).order_by(ChatReport.created_at.desc()).limit(100)).all()
        return {'items':[{'message_id':r.message_id,'reason':r.reason,'created_at':r.created_at,'body':(session.get(ChatMessage,r.message_id).body if session.get(ChatMessage,r.message_id) else '')} for r in rows]}

    @app.delete('/v1/admin/community/messages/{message_id}')
    def moderate(message_id:int,who=Depends(require_role('admin')),session=Depends(db)):
        row=session.get(ChatMessage,message_id)
        if row is None:raise HTTPException(404,'Xabar topilmadi')
        row.deleted=True;row.body='';record_audit(session,who.user_id,'community_delete','message',str(message_id));session.commit();return {'ok':True}
