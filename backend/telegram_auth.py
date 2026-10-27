"""Telegram HMAC validation. Raw launch data and bot tokens must never be logged."""
import hashlib
import hmac
import json
import re
import time
from urllib.parse import parse_qsl


def _unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('Duplicate field')
        result[key] = value
    return result


def verify_telegram(raw, bot_token, *, now=None):
    if not bot_token or not isinstance(raw, str) or len(raw) > 16000:
        raise ValueError('Invalid launch')
    if re.search(r'%(?![0-9a-fA-F]{2})', raw):
        raise ValueError('Invalid encoding')
    fields = _unique(parse_qsl(raw, keep_blank_values=True, strict_parsing=True,
                               encoding='utf-8', errors='strict', max_num_fields=32))
    received = fields.pop('hash', '')
    if not re.fullmatch(r'[0-9a-f]{64}', received):
        raise ValueError('Invalid signature')
    check = '\n'.join(f'{key}={value}' for key, value in sorted(fields.items()))
    secret = hmac.new(b'WebAppData', bot_token.encode(), hashlib.sha256).digest()
    expected = hmac.new(secret, check.encode(), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(received, expected):
        raise ValueError('Invalid signature')
    issued = fields.get('auth_date', '')
    if not re.fullmatch(r'[0-9]{1,12}', issued):
        raise ValueError('Invalid date')
    age = (time.time() if now is None else now) - int(issued)
    if age < -30 or age > 300:
        raise ValueError('Expired launch; reopen bot')
    user = json.loads(fields.get('user', ''), object_pairs_hook=_unique)
    if (not isinstance(user, dict) or type(user.get('id')) is not int
            or not 0 < user['id'] < 2**52 or user.get('is_bot') is True):
        raise ValueError('Invalid user')
    return user
