"""Environment-only deployment settings. Never loads local .env files."""
from dataclasses import dataclass, field
import os
import re
from sqlalchemy.engine import make_url
from backend.telegram_bot import public_url


def validate_database_url(value):
    try:
        url = make_url(value)
        if (url.drivername != 'postgresql+psycopg' or not url.host
                or not url.host.endswith('.neon.tech') or not url.database
                or url.query.get('sslmode') != 'verify-full'):
            raise ValueError()
    except Exception:
        raise ValueError('Neon PostgreSQL URL with psycopg and sslmode=verify-full required') from None
    return value


@dataclass(frozen=True)
class CloudSettings:
    database_url: str = field(repr=False)
    token: str = field(repr=False)
    webhook_secret: str = field(repr=False)
    mini_app_url: str
    bot_username: str = 'ustozjurnalistbot'

    @classmethod
    def from_environ(cls, values=None):
        env = os.environ if values is None else values
        db = validate_database_url(env.get('DATABASE_URL', ''))
        token = env.get('TELEGRAM_BOT_TOKEN', '')
        secret = env.get('TELEGRAM_WEBHOOK_SECRET', '')
        if not re.fullmatch(r'[0-9]{5,20}:[A-Za-z0-9_-]{20,150}', token):
            raise ValueError('TELEGRAM_BOT_TOKEN is missing or invalid')
        if not re.fullmatch(r'[A-Za-z0-9_-]{32,256}', secret):
            raise ValueError('Separate 32-256 character TELEGRAM_WEBHOOK_SECRET required')
        if secret == token:
            raise ValueError('Webhook secret must be separate from bot token')
        url = public_url(env.get('TELEGRAM_MINI_APP_URL', ''))
        from urllib.parse import urlsplit
        if urlsplit(url).path not in ('', '/'):
            raise ValueError('Mini App must be served from the public origin root')
        username = env.get('TELEGRAM_BOT_USERNAME', 'ustozjurnalistbot')
        if not re.fullmatch(r'[A-Za-z][A-Za-z0-9_]{4,31}', username):
            raise ValueError('Invalid Telegram bot username')
        return cls(db, token, secret, url, username)
