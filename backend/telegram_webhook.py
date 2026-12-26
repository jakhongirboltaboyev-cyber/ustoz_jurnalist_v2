"""Durable idempotency. A failed send rolls back and asks Telegram to retry.
Exactly-once external delivery cannot be guaranteed across a network failure.
"""
import hashlib
import json
import ssl
import time
from urllib.request import Request, urlopen
from urllib.error import HTTPError

import certifi
from fastapi import APIRouter, HTTPException, Request as WebRequest
from sqlalchemy import select
from sqlalchemy.orm import Session
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert

from backend.cloud_transport import MINI_PAGES_URL
from backend.telegram_handlers import reply_for_update
from backend.webhook_models import WebhookUpdate


class RetryDelivery(Exception):
    pass


class RejectDelivery(Exception):
    pass


class TelegramSender:
    def __init__(self, token):
        self._token = token

    def send(self, payload):
        request = Request('https://api.telegram.org/bot'+self._token+'/sendMessage',
                          data=json.dumps(payload).encode(), method='POST',
                          headers={'Content-Type': 'application/json'})
        try:
            with urlopen(request, timeout=8,
                         context=ssl.create_default_context(cafile=certifi.where())) as response:
                result = json.loads(response.read(65536))
            if not result.get('ok'):
                code = result.get('error_code', 500)
                if code not in (400, 403):
                    raise RetryDelivery()
                raise RejectDelivery()
        except HTTPError as error:
            if error.code not in (400, 403):
                raise RetryDelivery() from None
            raise RejectDelivery() from None
        except (RetryDelivery, RejectDelivery):
            raise
        except Exception:
            # urllib exceptions embed credential-bearing request URLs.
            raise RetryDelivery() from None


def unique_fields(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('duplicate field')
        result[key] = value
    return result


def process_update(engine, settings, sender, update):
    update_id = update.get('update_id')
    if type(update_id) is not int or not 0 <= update_id < 2**63:
        raise HTTPException(400, 'Invalid update')
    digest = hashlib.sha256(json.dumps(update, ensure_ascii=False, sort_keys=True,
                            separators=(',', ':'), allow_nan=False).encode()).hexdigest()
    key = {'bot_id': settings.token.split(':', 1)[0], 'update_id': update_id}
    dialect = pg_insert if engine.dialect.name == 'postgresql' else sqlite_insert
    # A single transaction serializes concurrent retries via the PK insert and
    # row lock. Failed external sends leave no falsely completed update.
    with Session(engine) as session, session.begin():
        session.execute(dialect(WebhookUpdate).values(**key, digest=digest)
                        .on_conflict_do_nothing(index_elements=['bot_id', 'update_id']))
        row = session.scalar(select(WebhookUpdate).where(
            WebhookUpdate.bot_id == key['bot_id'], WebhookUpdate.update_id == update_id)
            .with_for_update())
        if row.digest != digest:
            raise HTTPException(409, 'Update payload mismatch')
        if row.completed_at is not None:
            return {'ok': True, 'duplicate': True}
        reply = reply_for_update(update, MINI_PAGES_URL, settings.bot_username)
        delivery = 'ignored'
        if reply is not None:
            try:
                sender.send(reply)
                delivery = 'sent'
            except RejectDelivery:
                # e.g. bot blocked by recipient: retrying forever cannot help.
                delivery = 'rejected'
            except RetryDelivery:
                raise HTTPException(503, 'Delivery pending; retry') from None
        row.completed_at = int(time.time())
        row.delivery = delivery
    return {'ok': True}


def webhook_router(engine, settings, sender):
    router = APIRouter()

    @router.post('/telegram/webhook')
    async def webhook(request: WebRequest):
        try:
            raw = await request.body()
            update = json.loads(raw, object_pairs_hook=unique_fields,
                                parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
            json.dumps(update, allow_nan=False, ensure_ascii=False).encode('utf-8')
            if not isinstance(update, dict):
                raise ValueError()
        except (ValueError, UnicodeError, RecursionError):
            raise HTTPException(400, 'Invalid update') from None
        from starlette.concurrency import run_in_threadpool
        return await run_in_threadpool(process_update, engine, settings, sender, update)

    return router
