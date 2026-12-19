"""Private account API. No token/query/body logging. Run behind verified TLS."""
import hashlib
import json
import os
import re
import secrets
import time
import uuid
from contextlib import asynccontextmanager
from datetime import datetime, timezone

from pathlib import Path
from fastapi.staticfiles import StaticFiles
from backend.telegram_auth import verify_telegram

from fastapi import Depends, FastAPI, Header, HTTPException, Request, Response
from fastapi.responses import FileResponse
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import id_token
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import (JSON, BigInteger, ForeignKey, Integer, String, UniqueConstraint,
                        create_engine, delete, func, inspect, select, update)
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = 'users'
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    created_at: Mapped[int] = mapped_column(BigInteger, default=lambda: int(time.time()), server_default='0')
    status: Mapped[str] = mapped_column(String(16), default='active', server_default='active')


class Identity(Base):
    __tablename__ = 'auth_identities'
    __table_args__ = (UniqueConstraint('provider', 'subject'),)
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'))
    provider: Mapped[str] = mapped_column(String(16))
    subject: Mapped[str] = mapped_column(String(255))
    linked_at: Mapped[int] = mapped_column(BigInteger, default=lambda: int(time.time()), server_default='0')


class Profile(Base):
    __tablename__ = 'profiles'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    nickname: Mapped[str | None] = mapped_column(String(24), unique=True, nullable=True)
    avatar: Mapped[str | None] = mapped_column(String(2048), nullable=True)


class CVData(Base):
    __tablename__ = 'cv_data'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class Learning(Base):
    __tablename__ = 'learning_progress'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class TestResults(Base):
    __tablename__ = 'test_results'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class SyncRecord(Base):
    __tablename__ = 'sync_records'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    revision: Mapped[int] = mapped_column(Integer, default=0)
    snapshot: Mapped[dict | None] = mapped_column(JSON, nullable=True)
    mutation_id: Mapped[str | None] = mapped_column(String(64), nullable=True)
    digest: Mapped[str | None] = mapped_column(String(64), nullable=True)


class UserSession(Base):
    __tablename__ = 'user_sessions'
    token_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'))
    expires: Mapped[int] = mapped_column(BigInteger)


from backend.admin_models import AdminBase, UserRole, AdminAudit, AdminContent
from backend.community_models import ChatMessage, ChatBlock, ChatReport


class Input(BaseModel):
    model_config = ConfigDict(extra='forbid')


class Login(Input):
    id_token: str = Field(min_length=10, max_length=12000)


class TelegramLogin(Input):
    init_data: str = Field(min_length=10, max_length=16000)


class Nickname(Input):
    nickname: str = Field(min_length=4, max_length=24, pattern=r'^[a-zA-Z0-9_]+$')

    @field_validator('nickname')
    @classmethod
    def safe_nickname(cls, value):
        value = value.lower()
        if value in {'admin','administrator','support','system','ustozjurnalist','ustoz_jurnalist','moderator','root'}:
            raise ValueError('Bu username xizmat uchun rezerv qilingan')
        return value


class Sync(Input):
    base_revision: int = Field(ge=0)
    mutation_id: str = Field(min_length=16, max_length=64, pattern=r'^[a-zA-Z0-9_-]+$')
    snapshot: dict


class UserStatusUpdate(Input):
    status: str = Field(pattern=r'^(active|blocked)$')
    reason: str | None = Field(default=None, max_length=200)


class RoleGrant(Input):
    user_id: str = Field(min_length=36, max_length=36)
    role: str = Field(pattern=r'^(editor|admin)$')


class ContentUpdate(Input):
    status: str = Field(pattern=r'^(draft|published|archived)$')
    payload: dict


ROLE_LEVELS = {'user': 10, 'editor': 20, 'admin': 30, 'superadmin': 40}


def lock_active_user(session,user_id,*,active=True):
    user=session.scalar(select(User).where(User.id==user_id).with_for_update().execution_options(populate_existing=True))
    if user is None:raise HTTPException(401,'Sessiya yaroqsiz')
    if active and user.status!='active':raise HTTPException(403,'Hisob faol emas')
    return user


def get_user_roles(session: Session, user_id: str) -> set[str]:
    try:
        if 'user_roles' not in inspect(session.bind).get_table_names():
            return {'user'}
        roles = set(session.scalars(select(UserRole.role).where(UserRole.user_id == user_id)))
        return roles | {'user'}
    except Exception:
        return {'user'}


def record_audit(session: Session, actor_id: str, action: str, target_type: str,
                 target_id: str | None = None, metadata: dict | None = None):
    audit = AdminAudit(
        id=str(uuid.uuid4()),
        actor_user_id=actor_id,
        action=action,
        target_type=target_type,
        target_id=target_id,
        occurred_at=int(time.time()),
        metadata_redacted=metadata
    )
    session.add(audit)


def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(',', ':'),
                                    ensure_ascii=False).encode()).hexdigest()


def verify_google(token, audience):
    claims = id_token.verify_oauth2_token(token, GoogleRequest(), audience=audience)
    if (claims.get('aud') != audience or claims.get('iss') not in
            ('accounts.google.com', 'https://accounts.google.com') or
            not isinstance(claims.get('sub'), str) or not claims['sub'] or
            claims.get('exp', 0) <= time.time()):
        raise ValueError('Invalid claims')
    return claims


def create_app(database_url=None, audience=None, verifier=verify_google, *, testing=False, telegram_token=None,
               bootstrap=True, serve_web=True, engine_options=None, health_paths=('/health',), transport_policy='direct-https',
               apple_gateway=None, account_deletion_origin=None, owner_google_subject=None):
    # Only the cloud factory opts in; local policy never follows env/HTTP headers.
    if transport_policy not in ('direct-https', 'render-edge-https'):
        raise ValueError('Invalid transport policy')
    telegram_token = telegram_token or os.environ.get('TELEGRAM_BOT_TOKEN', '')
    url = database_url or os.environ.get('DATABASE_URL', '')
    audience = audience or os.environ.get('GOOGLE_WEB_CLIENT_ID', '')
    if not url:
        raise RuntimeError('DATABASE_URL is required')
    if not testing and not url.startswith('postgresql+psycopg://'):
        raise RuntimeError('Production requires PostgreSQL with psycopg')
    engine = create_engine(url, pool_pre_ping=True,
                           connect_args={'check_same_thread': False} if url.startswith('sqlite:') else {},
                           **(engine_options or {}))

    @asynccontextmanager
    async def lifespan(app):
        # Bootstrap v1 only. Later schema changes require an explicit migration.
        if bootstrap:
            Base.metadata.create_all(engine)
        yield
        engine.dispose()

    app = FastAPI(title='Ustoz private account API', lifespan=lifespan,
                  docs_url=None, redoc_url=None, openapi_url=None)

    app.state.engine = engine

    @app.middleware('http')
    async def secure_transport(request: Request, call_next):
        if (transport_policy == 'direct-https' and request.url.path not in health_paths
                and request.url.scheme != 'https'):
            return Response(status_code=426, content='HTTPS required')
        size = request.headers.get('content-length')
        if size and (not size.isdigit() or int(size) > 4_000_000):
            return Response(status_code=413)
        body = bytearray()
        async for chunk in request.stream():
            body.extend(chunk)
            if len(body) > 4_000_000:
                return Response(status_code=413)
        request._body = bytes(body)
        response = await call_next(request)
        response.headers['Cache-Control'] = 'no-store'
        response.headers['X-Content-Type-Options'] = 'nosniff'
        return response

    def db():
        with Session(engine) as session:
            yield session

    def auth(authorization: str = Header(default=''), session: Session = Depends(db)):
        if not authorization.startswith('Bearer ') or len(authorization) > 256:
            raise HTTPException(401, 'Kirish talab qilinadi')
        token_hash = hashlib.sha256(authorization[7:].encode()).hexdigest()
        entry = session.get(UserSession, token_hash)
        if entry is None or entry.expires <= int(time.time()):
            raise HTTPException(401, 'Sessiya tugagan')
        user = session.get(User, entry.user_id)
        if user is None or user.status == 'blocked':
            raise HTTPException(403, 'Hisob bloklangan yoki mavjud emas')
        return entry

    def has_owner_identity(session, user_id):
        expected = owner_google_subject or os.environ.get('USTOZ_OWNER_GOOGLE_SUB', '')
        if testing and not expected:
            return True
        if not expected:
            return False
        return session.scalar(select(Identity.user_id).where(
            Identity.user_id == user_id, Identity.provider == 'google', Identity.subject == expected)) is not None

    def roles_for(session, user_id):
        return get_user_roles(session, user_id) if has_owner_identity(session, user_id) else {'user'}

    def require_role(min_role: str):
        min_level = ROLE_LEVELS[min_role]
        def checker(who=Depends(auth), session: Session = Depends(db)):
            roles = roles_for(session, who.user_id)
            user_level = max(ROLE_LEVELS.get(r, 0) for r in roles)
            if user_level < min_level:
                raise HTTPException(403, 'Ushbu amal uchun yetarli huquq yo‘q')
            return who
        return checker

    @app.get('/health')
    def health():
        return {'status': 'ok'}

    def identity_user(session, provider, subject):
        identity = session.scalar(select(Identity).where(
            Identity.provider == provider, Identity.subject == subject))
        if identity is None:
            uid = str(uuid.uuid4())
            now = int(time.time())
            try:
                session.add(User(id=uid, created_at=now, status='active'))
                session.flush()
                session.add_all([
                    Identity(id=str(uuid.uuid4()), user_id=uid, provider=provider,
                             subject=subject, linked_at=now),
                    Profile(user_id=uid, nickname='uj_' + secrets.token_hex(8)
                            if provider == 'google' else None),
                    SyncRecord(user_id=uid, revision=0),
                ])
                # Keep the new identity, profile and session in one transaction.
                session.flush()
            except IntegrityError:
                session.rollback()
                identity = session.scalar(select(Identity).where(
                    Identity.provider == provider, Identity.subject == subject))
                if identity is None:
                    raise HTTPException(503, 'Qayta urinib ko‘ring') from None
                uid = identity.user_id
        else:
            uid = identity.user_id
        lock_active_user(session, uid)
        return uid

    def issue_session(session,uid,days=30):
        token=secrets.token_urlsafe(32);expires=int(time.time())+days*86400
        session.add(UserSession(token_hash=hashlib.sha256(token.encode()).hexdigest(),user_id=uid,expires=expires))
        session.commit()
        return {'session_token':token,'expires_at':expires,'user_id':uid}

    from backend.link_handoff import install_link_routes
    install_link_routes(app,db,auth,verifier,audience,telegram_token)
    from backend.apple_auth import install_apple_routes
    install_apple_routes(app,db,auth,identity_user,issue_session,testing=testing,gateway=apple_gateway)

    @app.post('/v1/auth/google')
    def login(body: Login, session: Session = Depends(db)):
        if not audience:
            raise HTTPException(503, 'Google OAuth hali sozlanmagan')
        try:
            claims = verifier(body.id_token, audience)
        except Exception:
            raise HTTPException(401, 'Google tasdig‘i yaroqsiz') from None
        # A test verifier is injected only by tests, never by environment flags.
        subject = claims.get('sub')
        if not subject or len(subject) > 255:
            raise HTTPException(401, 'Google tasdig‘i yaroqsiz')
        uid = identity_user(session, 'google', subject)
        picture = claims.get('picture', '')
        if (not session.get(Profile, uid).avatar and isinstance(picture, str)
                and picture.startswith('https://lh3.googleusercontent.com/') and len(picture) <= 2048):
            session.get(Profile, uid).avatar = picture
        if (claims.get('email_verified') is True
                and claims.get('email') == 'jakhongirboltaboyev@gmail.com'):
            record_audit(session, uid, 'owner_google_verified', 'user', uid,
                         {'google_subject_sha256': hashlib.sha256(subject.encode()).hexdigest()})
        # Verification evidence never grants a role by itself.
        token = secrets.token_urlsafe(32)
        expires = int(time.time()) + min(max(int(os.environ.get('SESSION_DAYS', '30')), 1), 30)*86400
        session.add(UserSession(token_hash=hashlib.sha256(token.encode()).hexdigest(),
                                user_id=uid, expires=expires))
        session.commit()
        return {'session_token': token, 'expires_at': expires, 'user_id': uid}

    @app.post('/v1/auth/telegram')
    def telegram_login(body: TelegramLogin, session: Session = Depends(db)):
        if not telegram_token:
            raise HTTPException(503, 'Telegram bot hali ulanmagan')
        try:
            user = verify_telegram(body.init_data, telegram_token)
        except (ValueError, TypeError, KeyError):
            raise HTTPException(401, 'Telegram tasdig‘i yaroqsiz; botni qayta oching') from None
        uid = identity_user(session, 'telegram', str(user['id']))
        token = secrets.token_urlsafe(32)
        expires = int(time.time()) + 86400
        session.add(UserSession(token_hash=hashlib.sha256(token.encode()).hexdigest(),
                                user_id=uid, expires=expires))
        session.commit()
        return {'session_token': token, 'expires_at': expires, 'user_id': uid}

    @app.get('/v1/me')
    def me(roles: bool = False, who=Depends(auth), session: Session = Depends(db)):
        profile = session.get(Profile, who.user_id)
        res = {'user_id': who.user_id, 'nickname': profile.nickname if profile else None,
               'avatar': profile.avatar if profile else None}
        if roles:
            user = session.get(User, who.user_id)
            user_roles = roles_for(session, who.user_id)
            res.update({
                'roles': sorted(list(user_roles)),
                'status': user.status if user else 'active',
                'created_at': user.created_at if user else 0,
            })
        return res

    @app.get('/v1/me/account')
    def me_account(who=Depends(auth), session: Session = Depends(db)):
        profile = session.get(Profile, who.user_id)
        user = session.get(User, who.user_id)
        user_roles = roles_for(session, who.user_id)
        return {
            'user_id': who.user_id,
            'nickname': profile.nickname if profile else None,
            'avatar': profile.avatar if profile else None,
            'roles': sorted(list(user_roles)),
            'status': user.status if user else 'active',
            'created_at': user.created_at if user else 0,
        }

    @app.get('/v1/me/identities')
    def me_identities(who=Depends(auth), session: Session = Depends(db)):
        identities = session.scalars(
            select(Identity).where(Identity.user_id == who.user_id).order_by(Identity.linked_at.asc())
        ).all()
        return {'identities': [{'provider': i.provider, 'linked_at': i.linked_at} for i in identities]}

    @app.post('/v1/auth/link/google')
    def link_google(body: Login, who=Depends(auth), session: Session = Depends(db)):
        session.scalar(select(User).where(User.id == who.user_id).with_for_update())
        if not audience:
            raise HTTPException(503, 'Google OAuth hali sozlanmagan')
        try:
            claims = verifier(body.id_token, audience)
        except Exception:
            raise HTTPException(401, 'Google tasdig‘i yaroqsiz') from None
        subject = claims.get('sub')
        if not subject or len(subject) > 255:
            raise HTTPException(401, 'Google tasdig‘i yaroqsiz')
        existing = session.scalar(
            select(Identity).where(Identity.provider == 'google', Identity.subject == subject).with_for_update()
        )
        if existing is not None:
            if existing.user_id == who.user_id:
                return {'status': 'already_linked', 'provider': 'google'}
            raise HTTPException(409, 'Ushbu Google hisobi boshqa profilga bog‘langan.')
        now = int(time.time())
        session.add(Identity(id=str(uuid.uuid4()), user_id=who.user_id,
                             provider='google', subject=subject, linked_at=now))
        picture = claims.get('picture', '')
        profile = session.get(Profile, who.user_id)
        if profile and not profile.avatar and isinstance(picture, str) and picture.startswith('https://lh3.googleusercontent.com/') and len(picture) <= 2048:
            profile.avatar = picture
        record_audit(session, who.user_id, 'link_google', 'user', who.user_id)
        try:
            session.commit()
        except IntegrityError:
            session.rollback()
            raise HTTPException(409, 'Hisob allaqachon bog‘langan; yangilang') from None
        return {'status': 'linked', 'provider': 'google'}

    @app.post('/v1/auth/link/telegram')
    def link_telegram(body: TelegramLogin, who=Depends(auth), session: Session = Depends(db)):
        session.scalar(select(User).where(User.id == who.user_id).with_for_update())
        if not telegram_token:
            raise HTTPException(503, 'Telegram bot hali ulanmagan')
        try:
            tg_user = verify_telegram(body.init_data, telegram_token)
        except (ValueError, TypeError, KeyError):
            raise HTTPException(401, 'Telegram tasdig‘i yaroqsiz; botni qayta oching') from None
        subject = str(tg_user['id'])
        existing = session.scalar(
            select(Identity).where(Identity.provider == 'telegram', Identity.subject == subject).with_for_update()
        )
        if existing is not None:
            if existing.user_id == who.user_id:
                return {'status': 'already_linked', 'provider': 'telegram'}
            raise HTTPException(409, 'Ushbu Telegram hisobi boshqa profilga bog‘langan.')
        now = int(time.time())
        session.add(Identity(id=str(uuid.uuid4()), user_id=who.user_id,
                             provider='telegram', subject=subject, linked_at=now))
        record_audit(session, who.user_id, 'link_telegram', 'user', who.user_id)
        try:
            session.commit()
        except IntegrityError:
            session.rollback()
            raise HTTPException(409, 'Hisob allaqachon bog‘langan; yangilang') from None
        return {'status': 'linked', 'provider': 'telegram'}

    @app.delete('/v1/auth/link/{provider}', status_code=204)
    def unlink_provider(provider: str, who=Depends(auth), session: Session = Depends(db)):
        session.scalar(select(User).where(User.id == who.user_id).with_for_update())
        if provider not in ('google', 'telegram', 'apple'):
            raise HTTPException(400, 'Noma’lum login provayderi')
        identities = session.scalars(select(Identity).where(Identity.user_id == who.user_id)).all()
        if len(identities) <= 1:
            raise HTTPException(400, 'Oxirgi kirish usulini uzib bo‘lmaydi. Kamida bitta login usuli qolishi shart.')
        target = next((i for i in identities if i.provider == provider), None)
        if target is None:
            raise HTTPException(404, 'Ushbu provayder hisobga ulanmagan.')
        if provider == 'apple': app.state.revoke_apple_user(session,who.user_id)
        session.delete(target)
        record_audit(session, who.user_id, f'unlink_{provider}', 'user', who.user_id)
        session.commit()
        return Response(status_code=204)

    @app.get('/v1/admin/users')
    def admin_list_users(limit: int = 20, offset: int = 0, query: str = '',
                         who=Depends(require_role('admin')), session: Session = Depends(db)):
        limit = min(max(limit, 1), 50)
        offset = max(offset, 0)
        stmt = select(User, Profile).join(Profile, User.id == Profile.user_id, isouter=True)
        if query:
            clean = query.strip().lower()
            stmt = stmt.where((User.id.ilike(f'%{clean}%')) | (Profile.nickname.ilike(f'%{clean}%')))
        total = session.scalar(select(func.count()).select_from(stmt.subquery())) or 0
        rows = session.execute(stmt.order_by(User.created_at.desc()).limit(limit).offset(offset)).all()
        items = []
        for u, p in rows:
            roles = sorted(list(roles_for(session, u.id)))
            items.append({
                'id': u.id,
                'nickname': p.nickname if p else None,
                'avatar': p.avatar if p else None,
                'status': u.status,
                'created_at': u.created_at,
                'roles': roles,
            })
        return {'items': items, 'total': total, 'limit': limit, 'offset': offset}

    @app.post('/v1/admin/users/{user_id}/status')
    def admin_set_user_status(user_id: str, body: UserStatusUpdate,
                              who=Depends(require_role('admin')), session: Session = Depends(db)):
        if user_id == who.user_id:
            raise HTTPException(400, 'O‘z hisobingiz holatini o‘zgartira olmaysiz.')
        target_user = session.get(User, user_id)
        if target_user is None:
            raise HTTPException(404, 'Foydalanuvchi topilmadi.')
        target_roles = roles_for(session, user_id)
        actor_roles = roles_for(session, who.user_id)
        if 'superadmin' in target_roles:
            raise HTTPException(403, 'Superadmin hisobini bloklash taqiqlanadi.')
        if 'admin' in target_roles and 'superadmin' not in actor_roles:
            raise HTTPException(403, 'Admin hisobini faqat Superadmin bloklashi mumkin.')
        old_status = target_user.status
        target_user.status = body.status
        record_audit(session, who.user_id, f'user_status_{body.status}', 'user', user_id,
                     {'previous_status': old_status, 'new_status': body.status, 'reason': body.reason})
        session.commit()
        return {'user_id': user_id, 'status': body.status}

    @app.post('/v1/admin/roles')
    def admin_grant_role(body: RoleGrant, who=Depends(require_role('superadmin')), session: Session = Depends(db)):
        target_user = session.get(User, body.user_id)
        if target_user is None:
            raise HTTPException(404, 'Foydalanuvchi topilmadi.')
        if not has_owner_identity(session, body.user_id):
            raise HTTPException(403, 'Boshqaruv vakolati faqat tasdiqlangan loyiha egasiga beriladi.')
        existing = session.scalar(select(UserRole).where(
            UserRole.user_id == body.user_id, UserRole.role == body.role))
        if existing is not None:
            return {'user_id': body.user_id, 'role': body.role, 'status': 'already_granted'}
        now = int(time.time())
        session.add(UserRole(user_id=body.user_id, role=body.role, granted_by=who.user_id, granted_at=now))
        record_audit(session, who.user_id, f'role_grant_{body.role}', 'user_role', body.user_id, {'role': body.role})
        session.commit()
        return {'user_id': body.user_id, 'role': body.role, 'status': 'granted'}

    @app.delete('/v1/admin/roles/{user_id}/{role}', status_code=204)
    def admin_revoke_role(user_id: str, role: str, who=Depends(require_role('superadmin')), session: Session = Depends(db)):
        if role == 'superadmin':
            superadmins = session.scalars(select(UserRole).where(UserRole.role == 'superadmin').order_by(UserRole.user_id).with_for_update()).all()
            if len(superadmins) <= 1 and any(s.user_id == user_id for s in superadmins):
                raise HTTPException(400, 'Oxirgi Superadmin rolini bekor qilib bo‘lmaydi.')
        existing = session.scalar(select(UserRole).where(
            UserRole.user_id == user_id, UserRole.role == role))
        if existing is None:
            raise HTTPException(404, 'Ushbu rol foydalanuvchida yo‘q.')
        session.delete(existing)
        record_audit(session, who.user_id, f'role_revoke_{role}', 'user_role', user_id, {'role': role})
        session.commit()
        return Response(status_code=204)

    @app.get('/v1/admin/audit')
    def admin_audit_log(limit: int = 20, offset: int = 0, who=Depends(require_role('admin')), session: Session = Depends(db)):
        limit = min(max(limit, 1), 100)
        offset = max(offset, 0)
        total = session.scalar(select(func.count(AdminAudit.id))) or 0
        entries = session.scalars(select(AdminAudit).order_by(AdminAudit.occurred_at.desc()).limit(limit).offset(offset)).all()
        items = [{
            'id': a.id,
            'actor_user_id': a.actor_user_id,
            'action': a.action,
            'target_type': a.target_type,
            'target_id': a.target_id,
            'occurred_at': a.occurred_at,
            'metadata': a.metadata_redacted,
        } for a in entries]
        return {'items': items, 'total': total, 'limit': limit, 'offset': offset}

    @app.get('/v1/admin/content')
    def admin_list_content(who=Depends(require_role('editor')), session: Session = Depends(db)):
        contents = session.scalars(select(AdminContent).order_by(AdminContent.updated_at.desc())).all()
        return {'items': [{'content_key': c.content_key, 'status': c.status, 'updated_by': c.updated_by, 'updated_at': c.updated_at} for c in contents]}

    @app.get('/v1/admin/content/{content_key}')
    def admin_get_content(content_key: str, who=Depends(require_role('editor')), session: Session = Depends(db)):
        c = session.get(AdminContent, content_key)
        if c is None:
            raise HTTPException(404, 'Kontent topilmadi')
        return {'content_key': c.content_key, 'status': c.status, 'payload': c.payload, 'updated_by': c.updated_by, 'updated_at': c.updated_at}

    @app.put('/v1/admin/content/{content_key}')
    def admin_update_content(content_key: str, body: ContentUpdate, who=Depends(require_role('editor')), session: Session = Depends(db)):
        if content_key.startswith('news:'):
            from backend.release_features import validate_news
            try: validate_news(body.payload)
            except (ValueError, TypeError): raise HTTPException(422, 'Yangilik sarlavhasi va HTTPS havolalarini tekshiring') from None
        roles = roles_for(session, who.user_id)
        actor_level = max(ROLE_LEVELS.get(r, 0) for r in roles)
        if body.status in ('published', 'archived') and actor_level < ROLE_LEVELS['admin']:
            raise HTTPException(403, 'Nashr qilish yoki arxivlash uchun kamida Admin roli talab qilinadi.')
        c = session.get(AdminContent, content_key, with_for_update=True)
        if c is not None and c.status != 'draft' and actor_level < ROLE_LEVELS['admin']:
            raise HTTPException(403, 'Nashr qilingan kontentni faqat Admin o‘zgartiradi')
        now = int(time.time())
        old_status = c.status if c else None
        if c is None:
            c = AdminContent(content_key=content_key, status=body.status, payload=body.payload, updated_by=who.user_id, updated_at=now)
            session.add(c)
        else:
            c.status = body.status
            c.payload = body.payload
            c.updated_by = who.user_id
            c.updated_at = now
        record_audit(session, who.user_id, f'content_{body.status}', 'content', content_key, {'previous_status': old_status, 'new_status': body.status})
        session.commit()
        return {'content_key': content_key, 'status': body.status, 'updated_at': now}

    @app.get('/v1/admin/stats')
    def admin_stats(who=Depends(require_role('admin')), session: Session = Depends(db)):
        now = int(time.time())
        total_users = session.scalar(select(func.count(User.id))) or 0
        active_users = session.scalar(select(func.count(User.id)).where(User.status == 'active')) or 0
        blocked_users = session.scalar(select(func.count(User.id)).where(User.status == 'blocked')) or 0
        active_sessions = session.scalar(select(func.count(UserSession.token_hash)).where(UserSession.expires > now)) or 0
        synced_records = session.scalar(select(func.count(SyncRecord.user_id)).where(SyncRecord.snapshot.is_not(None))) or 0
        audit_count = session.scalar(select(func.count(AdminAudit.id))) or 0
        return {
            'total_users': total_users,
            'active_users': active_users,
            'blocked_users': blocked_users,
            'active_sessions': active_sessions,
            'synced_records': synced_records,
            'audit_events': audit_count,
        }

    @app.put('/v1/me/nickname')
    def nickname(body: Nickname, who=Depends(auth), session: Session = Depends(db)):
        profile = session.get(Profile, who.user_id)
        lock_active_user(session, who.user_id)
        taken = session.scalar(select(Profile.user_id).where(
            func.lower(Profile.nickname) == body.nickname, Profile.user_id != who.user_id))
        if taken:
            raise HTTPException(409, 'Bu nik band')
        profile.nickname = body.nickname
        try:
            session.commit()
        except IntegrityError:
            session.rollback()
            raise HTTPException(409, 'Bu nik band') from None
        return {'nickname': profile.nickname}

    @app.get('/v1/me/nickname/availability')
    def nickname_availability(value: str, who=Depends(auth), session: Session = Depends(db)):
        try:
            normalized = Nickname(nickname=value).nickname
        except ValueError:
            raise HTTPException(422, 'Username 4–24 ta harf, raqam yoki _; xizmat nomlari rezerv qilingan') from None
        owner = session.scalar(select(Profile.user_id).where(func.lower(Profile.nickname) == normalized))
        return {'nickname': normalized, 'available': owner is None or owner == who.user_id}

    @app.get('/v1/me/sessions')
    def own_sessions(who=Depends(auth), session: Session = Depends(db)):
        # Never return bearer token or its persisted hash as a session identifier.
        now = int(time.time())
        entries = session.scalars(select(UserSession).where(UserSession.user_id == who.user_id,
            UserSession.expires > now).order_by(UserSession.expires.desc()).limit(100)).all()
        return {'sessions': [{'expires_at': e.expires, 'current': e.token_hash == who.token_hash} for e in entries], 'limit': 100}

    @app.post('/v1/me/sessions/revoke-others', status_code=204)
    def revoke_other_sessions(who=Depends(auth), session: Session = Depends(db)):
        lock_active_user(session, who.user_id)
        session.execute(delete(UserSession).where(UserSession.user_id == who.user_id,
            UserSession.token_hash != who.token_hash))
        session.commit()
        return Response(status_code=204)

    @app.post('/v1/auth/logout', status_code=204)
    def logout(authorization: str = Header(default=''), session: Session = Depends(db)):
        if not authorization.startswith('Bearer ') or not 8 <= len(authorization) <= 256:
            raise HTTPException(401, 'Kirish talab qilinadi')
        token_hash = hashlib.sha256(authorization[7:].encode()).hexdigest()
        session.execute(delete(UserSession).where(UserSession.token_hash == token_hash))
        session.commit()
        return Response(status_code=204)

    @app.get('/v1/sync')
    def download(who=Depends(auth), session: Session = Depends(db)):
        record = session.get(SyncRecord, who.user_id)
        return {'revision': record.revision, 'snapshot': record.snapshot}

    @app.put('/v1/sync')
    def upload(body: Sync, who=Depends(auth), session: Session = Depends(db)):
        if (body.snapshot.get('schemaVersion') != 1 or
                any(key in body.snapshot and not isinstance(body.snapshot[key], expected) for key, expected in
                    [('cv', dict), ('user', dict), ('completed', list), ('attempts', list), ('progress', list)])):
            raise HTTPException(422, 'Snapshot versiyasi mos emas')
        # Lock existing row: a second request cannot overwrite a newer revision.
        lock_active_user(session,who.user_id)
        record = session.scalar(select(SyncRecord).where(
            SyncRecord.user_id == who.user_id).with_for_update())
        content_hash = digest(body.snapshot)
        if record.mutation_id == body.mutation_id:
            if record.digest != content_hash:
                raise HTTPException(409, 'So‘rov identifikatori qayta ishlatilgan')
            return {'revision': record.revision}
        if record.revision != body.base_revision:
            raise HTTPException(409, 'Yangi nusxa mavjud. Tanlov talab qilinadi')
        # Old clients do not know these fields. A legacy CV/progress update
        # must not erase private module snapshots written by a newer client.
        effective_snapshot = dict(body.snapshot)
        prior_snapshot = record.snapshot or {}
        for field in ('moduleStores','moduleSyncConsent'):
            if field not in effective_snapshot and field in prior_snapshot:
                effective_snapshot[field] = prior_snapshot[field]
        record.revision += 1
        record.snapshot = effective_snapshot
        record.mutation_id = body.mutation_id
        record.digest = content_hash  # Idempotency hashes the received request.
        projections = [(CVData, effective_snapshot.get('cv', {})),
                       (Learning, {k: effective_snapshot.get(k) for k in
                                   ('completed', 'progress', 'journalismLessonOne', 'moduleStores')}),
                       (TestResults, {k: effective_snapshot.get(k) for k in
                                      ('attempts', 'fakeNewsRounds', 'soloRecords')})]
        for model, data in projections:
            existing = session.get(model, who.user_id)
            if existing is None:
                session.add(model(user_id=who.user_id, data=data))
            else:
                existing.data = data
        session.commit()
        return {'revision': record.revision}

    def remove_account(session, user_id):
        manual_apple=app.state.revoke_apple_user(session,user_id)
        app.state.link_requests.purge_owner(user_id)
        app.state.pdf_store.purge_owner(user_id)
        # Explicit deletion also works in test SQLite without relying on FK pragma.
        if 'community_messages' in inspect(session.bind).get_table_names():
            session.execute(delete(ChatMessage).where(ChatMessage.user_id == user_id))
            session.execute(delete(ChatBlock).where((ChatBlock.user_id == user_id) | (ChatBlock.blocked_id == user_id)))
            session.execute(delete(ChatReport).where(ChatReport.user_id == user_id))
        for model in (UserSession, CVData, Learning, TestResults, SyncRecord, Profile, Identity):
            session.execute(delete(model).where(model.user_id == user_id))
        if 'user_roles' in inspect(session.bind).get_table_names():
            session.execute(delete(UserRole).where(UserRole.user_id == user_id))
        session.execute(delete(User).where(User.id == user_id))
        session.commit()
        return Response(status_code=204,headers={'X-Apple-Revocation':'manual'} if manual_apple else {})

    @app.delete('/v1/me', status_code=204)
    def remove(who=Depends(auth), session: Session = Depends(db)):
        lock_active_user(session, who.user_id, active=False)
        return remove_account(session, who.user_id)

    if account_deletion_origin is not None:
        from backend.account_deletion import install_account_deletion
        install_account_deletion(app, db, account_deletion_origin, audience, verifier, remove_account)

    from backend.release_features import install_release_routes
    install_release_routes(app, db, auth, require_role)
    from backend.cv_delivery import install_pdf_routes
    install_pdf_routes(app, auth)

    web_root = Path(__file__).resolve().parent.parent / 'build' / 'web'
    if serve_web and web_root.is_dir():
        # Only the compiled public directory is exposed, never source or .env.
        @app.api_route('/privacy-policy', methods=['GET', 'HEAD'], include_in_schema=False)
        async def privacy_policy_page():
            return FileResponse(web_root / 'privacy-policy.html', media_type='text/html')
        app.mount('/', StaticFiles(directory=web_root, html=True), name='miniapp')
    return app
