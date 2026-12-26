"""Render ASGI factory. No dotenv, polling, setWebhook or startup DDL."""
from contextlib import asynccontextmanager
import hmac
import logging
import os
from pathlib import Path
from urllib.parse import urlsplit

from fastapi import Response, Request
from fastapi.responses import FileResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from starlette.middleware.trustedhost import TrustedHostMiddleware
from starlette.concurrency import run_in_threadpool

from backend.app import create_app as local_app
from backend.cloud_config import CloudSettings
from backend.cloud_transport import (MINI_PAGES_URL, CloudTransportMiddleware, DIRECT_HTTPS, RENDER_EDGE,
                                     public_origin, transport_mode)
from backend.telegram_webhook import TelegramSender, webhook_router

MIGRATION_HEAD = '0005_apple_credentials'
SUPPORTED_SCHEMAS = {'0004_community', MIGRATION_HEAD}


def schema_ready(engine):
    with engine.connect() as connection:
        revision = connection.execute(text('SELECT version_num FROM alembic_version')).scalar()
        if revision not in SUPPORTED_SCHEMAS:
            raise RuntimeError('Cloud migrations required')
        if os.environ.get('APPLE_ENABLED','0')=='1':
            connection.execute(text('SELECT identity_id, encrypted_refresh FROM apple_credentials LIMIT 0'))
        connection.execute(text('SELECT update_id FROM telegram_updates LIMIT 0'))
        connection.execute(text('SELECT id, created_at, status FROM users LIMIT 0'))
        connection.execute(text('SELECT user_id, provider, subject, linked_at FROM auth_identities LIMIT 0'))
        connection.execute(text('SELECT user_id, nickname, avatar FROM profiles LIMIT 0'))
        connection.execute(text('SELECT token_hash, user_id, expires FROM user_sessions LIMIT 0'))
        connection.execute(text('SELECT user_id, revision, snapshot, mutation_id, digest FROM sync_records LIMIT 0'))
        connection.execute(text('SELECT user_id, data FROM cv_data LIMIT 0'))
        connection.execute(text('SELECT user_id, data FROM learning_progress LIMIT 0'))
        connection.execute(text('SELECT user_id, data FROM test_results LIMIT 0'))
        connection.execute(text('SELECT user_id FROM user_roles LIMIT 0'))
        connection.execute(text('SELECT id FROM admin_audit LIMIT 0'))
        connection.execute(text('SELECT content_key FROM admin_contents LIMIT 0'))
        connection.execute(text('SELECT id FROM community_messages LIMIT 0'))
        connection.execute(text('SELECT message_id FROM community_reports LIMIT 0'))
        connection.execute(text('SELECT blocked_id FROM community_blocks LIMIT 0'))


def create_app(*, settings=None, sender=None, testing=False, web_root=None):
    if not testing and (settings is not None or sender is not None or web_root is not None):
        raise ValueError('Test injection is not permitted in production')
    settings = settings or CloudSettings.from_environ()
    origin = public_origin(settings.mini_app_url)
    if settings.transport not in (DIRECT_HTTPS, RENDER_EDGE):
        raise ValueError('Invalid cloud transport policy')
    if not testing and settings.transport != transport_mode(os.environ):
        raise ValueError('Cloud transport policy mismatch')
    options = {'hide_parameters': True}
    if settings.database_url.startswith('postgresql'):
        options.update(pool_size=2, max_overflow=2, pool_timeout=10, pool_recycle=300)
    app = local_app(settings.database_url, telegram_token=settings.token,
                    testing=testing, bootstrap=False, serve_web=False, engine_options=options, health_paths=('/health', '/ready'),
                    transport_policy=settings.transport, account_deletion_origin=origin)
    engine = app.state.engine
    root = Path(web_root) if web_root is not None else Path(__file__).resolve().parent.parent/'build/web'
    if not (root/'index.html').is_file():
        engine.dispose()
        raise RuntimeError('Compiled Flutter Web build/web/index.html is required')
    sender = sender or TelegramSender(settings.token)
    app.include_router(webhook_router(engine, settings, sender))

    @app.get('/ready')
    async def ready():
        try:
            await run_in_threadpool(schema_ready, engine)
            return {'status': 'ready'}
        except Exception:
            return Response('Not ready', status_code=503)

    previous = app.router.lifespan_context
    @asynccontextmanager
    async def lifespan(application):
        try:
            await run_in_threadpool(schema_ready, engine)
        except Exception:
            engine.dispose()
            raise RuntimeError('Cloud database unavailable or migrations required') from None
        async with previous(application):
            yield
    app.router.lifespan_context = lifespan

    @app.middleware('http')
    async def boundary(request: Request, call_next):
        if request.url.path == '/telegram/webhook':
            if request.method != 'POST':
                return Response(status_code=405)
            values = request.headers.getlist('x-telegram-bot-api-secret-token')
            if len(values) != 1 or not hmac.compare_digest(
                    values[0].encode(), settings.webhook_secret.encode()):
                return Response(status_code=403)
            if request.headers.get('content-type', '').split(';')[0].strip().lower() != 'application/json':
                return Response(status_code=415)
            data = bytearray()
            try:
                async for chunk in request.stream():
                    data.extend(chunk)
                    if len(data) > 65536:
                        return Response(status_code=413)
            except Exception:
                return Response(status_code=400)
            request._body = bytes(data)
        try:
            response = await call_next(request)
        except Exception:
            # Never log SQL parameters, Telegram payloads, URLs or exceptions.
            logging.getLogger(__name__).warning('Cloud request failed; private details suppressed')
            return Response('Service temporarily unavailable', status_code=503)
        if request.url.path in ('/delete-account', '/delete-account.html', '/privacy-policy', '/privacy-policy.html'):
            response.headers['X-Frame-Options'] = 'DENY'
            response.headers['Referrer-Policy'] = 'strict-origin-when-cross-origin'
            response.headers['Cross-Origin-Opener-Policy'] = 'same-origin-allow-popups'
            response.headers['Content-Security-Policy'] = (
                "default-src 'none'; base-uri 'none'; frame-ancestors 'none'; "
                "script-src 'self' https://accounts.google.com/gsi/client; "
                "connect-src 'self' https://accounts.google.com/gsi/; "
                "frame-src https://accounts.google.com/gsi/; "
                "style-src 'unsafe-inline' https://accounts.google.com/gsi/style"
            )
        return response

    app.add_middleware(TrustedHostMiddleware,
                       allowed_hosts=[urlsplit(origin).hostname], www_redirect=False)
    app.add_middleware(CloudTransportMiddleware, origin=origin, mode=settings.transport)
    app.state.public_origin = origin
    # Google Play requires a stable, public account-deletion URL. Keep the
    # legacy .html address working while exposing the requested canonical path.
    @app.get('/delete-account', include_in_schema=False)
    async def delete_account_page():
        return FileResponse(root / 'delete-account.html', media_type='text/html')
    @app.api_route('/privacy-policy', methods=['GET', 'HEAD'], include_in_schema=False)
    async def privacy_policy_page():
        return FileResponse(root / 'privacy-policy.html', media_type='text/html')
    from fastapi import Depends
    from backend.mini import database, register_mini
    register_mini(app, Depends(database))
    @app.api_route('/', methods=['GET', 'HEAD'], include_in_schema=False)
    @app.api_route('/index.html', methods=['GET', 'HEAD'], include_in_schema=False)
    async def mini_launch():
        return RedirectResponse(MINI_PAGES_URL, headers={'Cache-Control': 'no-store'})

    app.mount('/', StaticFiles(directory=root, html=True), name='miniapp')
    return app
