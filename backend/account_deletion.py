"""Same-origin, single-use Google proof for browser account deletion."""
import hmac
import re

from fastapi import Depends, HTTPException, Request, Response
from sqlalchemy import select
from starlette.concurrency import run_in_threadpool

from backend.app import Identity, lock_active_user
from backend.apple_auth import Challenges

COOKIE = '__Host-ustoz-delete'
RANDOM_VALUE = re.compile(r'[A-Za-z0-9_-]{43}')


def install_account_deletion(app, db, origin, audience, verifier, remove_account):
    challenges = Challenges()

    def require_browser_origin(request):
        if request.headers.getlist('origin') != [origin]:
            raise HTTPException(403, 'Sahifani o‘z manzilidan oching')
        if not audience:
            raise HTTPException(503, 'Google orqali tasdiqlash hozir mavjud emas')

    @app.post('/v1/account-deletion/challenge')
    def challenge(request: Request, response: Response):
        require_browser_origin(request)
        proof = challenges.issue()
        response.set_cookie(COOKIE, proof['state'], max_age=300, path='/',
                            secure=True, httponly=True, samesite='strict')
        return {'client_id': audience, 'challenge_id': proof['challenge_id'],
                'nonce': proof['nonce_hash']}

    def delete_verified(session, key, state, token):
        try:
            nonce = challenges.take(key, state)
        except HTTPException:
            raise HTTPException(401, 'Tasdiqlashni qaytadan boshlang') from None
        try:
            claims = verifier(token, audience)
            signed_nonce = claims.get('nonce')
            subject = claims.get('sub')
            if (not isinstance(signed_nonce, str) or not signed_nonce.isascii()
                    or not hmac.compare_digest(signed_nonce, nonce)
                    or not isinstance(subject, str) or not 1 <= len(subject) <= 255):
                raise ValueError('Google proof mismatch')
        except Exception:
            raise HTTPException(401, 'Google tasdig‘i yaroqsiz. Qaytadan boshlang.') from None

        linked_account = select(Identity.user_id).where(
            Identity.provider == 'google', Identity.subject == subject)
        user_id = session.scalar(linked_account)
        if user_id is None:
            raise HTTPException(404, 'Bu Google hisobi Ustoz jurnalist akkauntiga bog‘lanmagan')
        lock_active_user(session, user_id, active=False)
        # Account linking/unlinking locks the user too. Recheck after taking that lock.
        if session.scalar(linked_account) != user_id:
            raise HTTPException(409, 'Hisob bog‘lanishi o‘zgargan. Qaytadan boshlang.')
        return remove_account(session, user_id)

    @app.post('/v1/account-deletion/confirm', status_code=204)
    async def confirm(request: Request, session=Depends(db)):
        require_browser_origin(request)
        if request.headers.get('content-type', '').partition(';')[0].strip() != 'application/json':
            raise HTTPException(415, 'JSON talab qilinadi')
        if len(await request.body()) > 13000:
            raise HTTPException(413, 'Tasdiq hajmi chegaradan oshdi')
        try:
            body = await request.json()
        except (ValueError, RecursionError):
            raise HTTPException(400, 'Tasdiq yaroqsiz') from None
        if (not isinstance(body, dict) or set(body) != {'challenge_id', 'id_token', 'confirm'}
                or body['confirm'] is not True):
            raise HTTPException(400, 'O‘chirishni aniq tasdiqlang')
        key, token = body['challenge_id'], body['id_token']
        state = request.cookies.get(COOKIE, '')
        if (not isinstance(key, str) or not RANDOM_VALUE.fullmatch(key)
                or not RANDOM_VALUE.fullmatch(state)
                or not isinstance(token, str) or not 10 <= len(token) <= 12000):
            raise HTTPException(401, 'Tasdiqlashni qaytadan boshlang')
        response = await run_in_threadpool(delete_verified, session, key, state, token)
        response.delete_cookie(COOKIE, path='/', secure=True, httponly=True, samesite='strict')
        return response
