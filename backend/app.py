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
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import id_token
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import (JSON, BigInteger, ForeignKey, Integer, String, UniqueConstraint,
                        create_engine, delete, select, update)
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = 'users'
    id: Mapped[str] = mapped_column(String(36), primary_key=True)


class Identity(Base):
    __tablename__ = 'auth_identities'
    __table_args__ = (UniqueConstraint('provider', 'subject'),)
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'))
    provider: Mapped[str] = mapped_column(String(16))
    subject: Mapped[str] = mapped_column(String(255))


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


class Input(BaseModel):
    model_config = ConfigDict(extra='forbid')


class Login(Input):
    id_token: str = Field(min_length=10, max_length=12000)


class TelegramLogin(Input):
    init_data: str = Field(min_length=10, max_length=16000)


class Nickname(Input):
    nickname: str = Field(min_length=3, max_length=24, pattern=r'^[a-zA-Z0-9_]+$')


class Sync(Input):
    base_revision: int = Field(ge=0)
    mutation_id: str = Field(min_length=16, max_length=64, pattern=r'^[a-zA-Z0-9_-]+$')
    snapshot: dict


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
               bootstrap=True, serve_web=True, engine_options=None, health_paths=('/health',), transport_policy='direct-https'):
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
        return entry

    @app.get('/health')
    def health():
        return {'status': 'ok'}

    def identity_user(session, provider, subject):
        identity = session.scalar(select(Identity).where(
            Identity.provider == provider, Identity.subject == subject))
        if identity is None:
            uid = str(uuid.uuid4())
            session.add(User(id=uid))
            session.flush()
            session.add_all([Identity(id=str(uuid.uuid4()), user_id=uid,
                                     provider=provider, subject=subject),
                             Profile(user_id=uid), SyncRecord(user_id=uid, revision=0)])
            try:
                session.commit()
            except IntegrityError:
                session.rollback()
                identity = session.scalar(select(Identity).where(
                    Identity.provider == provider, Identity.subject == subject))
                if identity is None:
                    raise HTTPException(503, 'Qayta urinib ko‘ring') from None
                uid = identity.user_id
        else:
            uid = identity.user_id
        return uid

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
        if isinstance(picture, str) and picture.startswith('https://lh3.googleusercontent.com/') and len(picture) <= 2048:
            session.get(Profile, uid).avatar = picture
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
    def me(who=Depends(auth), session: Session = Depends(db)):
        profile = session.get(Profile, who.user_id)
        return {'user_id': who.user_id, 'nickname': profile.nickname,
                'avatar': profile.avatar}

    @app.put('/v1/me/nickname')
    def nickname(body: Nickname, who=Depends(auth), session: Session = Depends(db)):
        profile = session.get(Profile, who.user_id)
        profile.nickname = body.nickname.lower()
        try:
            session.commit()
        except IntegrityError:
            session.rollback()
            raise HTTPException(409, 'Bu nik band') from None
        return {'nickname': profile.nickname}

    @app.post('/v1/auth/logout', status_code=204)
    def logout(who=Depends(auth), session: Session = Depends(db)):
        session.delete(who)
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
        record = session.scalar(select(SyncRecord).where(
            SyncRecord.user_id == who.user_id).with_for_update())
        content_hash = digest(body.snapshot)
        if record.mutation_id == body.mutation_id:
            if record.digest != content_hash:
                raise HTTPException(409, 'So‘rov identifikatori qayta ishlatilgan')
            return {'revision': record.revision}
        if record.revision != body.base_revision:
            raise HTTPException(409, 'Yangi nusxa mavjud. Tanlov talab qilinadi')
        record.revision += 1
        record.snapshot = body.snapshot
        record.mutation_id = body.mutation_id
        record.digest = content_hash
        projections = [(CVData, body.snapshot.get('cv', {})),
                       (Learning, {k: body.snapshot.get(k) for k in
                                   ('completed', 'progress', 'journalismLessonOne')}),
                       (TestResults, {k: body.snapshot.get(k) for k in
                                      ('attempts', 'fakeNewsRounds', 'soloRecords')})]
        for model, data in projections:
            existing = session.get(model, who.user_id)
            if existing is None:
                session.add(model(user_id=who.user_id, data=data))
            else:
                existing.data = data
        session.commit()
        return {'revision': record.revision}

    @app.delete('/v1/me', status_code=204)
    def remove(who=Depends(auth), session: Session = Depends(db)):
        # Explicit deletion also works in test SQLite without relying on FK pragma.
        for model in (UserSession, CVData, Learning, TestResults, SyncRecord, Profile, Identity):
            session.execute(delete(model).where(model.user_id == who.user_id))
        session.execute(delete(User).where(User.id == who.user_id))
        session.commit()
        return Response(status_code=204)

    web_root = Path(__file__).resolve().parent.parent / 'build' / 'web'
    if serve_web and web_root.is_dir():
        # Only the compiled public directory is exposed, never source or .env.
        app.mount('/', StaticFiles(directory=web_root, html=True), name='miniapp')
    return app
