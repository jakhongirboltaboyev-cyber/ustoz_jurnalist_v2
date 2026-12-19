"""Account deletion uses only synthetic identities and a disposable database."""
from pathlib import Path
import shutil
import time
from unittest.mock import patch

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from backend.account_deletion import COOKIE
from backend.app import CVData, Identity, Learning, Profile, SyncRecord, TestResults as Results, User, UserSession
from backend.cloud import create_app
from backend.cloud_config import CloudSettings
from backend.cloud_migrate import migrate
from backend.cloud_transport import RENDER_EDGE
from backend.community_models import ChatMessage

ORIGIN = 'https://app.test'
HEADERS = {'Origin': ORIGIN}
AUDIENCE = 'synthetic-deletion-audience'
CHALLENGE = '/v1/account-deletion/challenge'
CONFIRM = '/v1/account-deletion/confirm'
WEB_SOURCE = Path(__file__).resolve().parents[2] / 'web'


@pytest.fixture
def client(deployment_url, tmp_path, monkeypatch):
    monkeypatch.setenv('GOOGLE_WEB_CLIENT_ID', AUDIENCE)
    monkeypatch.delenv('APPLE_ENABLED', raising=False)
    migrate(deployment_url, testing=True)
    web_root = tmp_path / 'flutter-web'
    web_root.mkdir()
    (web_root / 'index.html').write_text('Flutter web fixture')
    for name in ('delete-account.html', 'delete-account.js', 'privacy.html', 'privacy-policy.html'):
        shutil.copyfile(WEB_SOURCE / name, web_root / name)

    settings = CloudSettings(deployment_url, '123456789:synthetic-test-bot',
                             'synthetic_webhook_secret_123456789', ORIGIN, transport=RENDER_EDGE)
    app = create_app(settings=settings, testing=True, web_root=web_root)
    with TestClient(app, base_url=ORIGIN) as browser:
        yield browser


def claims(sub, **values):
    return {'sub': sub, 'aud': AUDIENCE, 'iss': 'https://accounts.google.com',
            'exp': time.time() + 300, **values}


def login(client, sub):
    with patch('backend.app.id_token.verify_oauth2_token', return_value=claims(sub)):
        response = client.post('/v1/auth/google', json={'id_token': 'synthetic-login-token'})
    assert response.status_code == 200
    return response.json()['user_id'], {'Authorization': 'Bearer ' + response.json()['session_token']}


def challenge(client):
    response = client.post(CHALLENGE, headers=HEADERS)
    assert response.status_code == 200
    cookie = response.headers['set-cookie']
    for attribute in ('HttpOnly', 'Secure', 'SameSite=strict', 'Max-Age=300', 'Path=/'):
        assert attribute in cookie
    return response.json()


def confirm(client, proof, sub, **token_overrides):
    body = {'challenge_id': proof['challenge_id'], 'id_token': 'synthetic-deletion-token',
            'confirm': True}
    verified = claims(sub, nonce=proof['nonce'])
    verified.update(token_overrides)
    with patch('backend.app.id_token.verify_oauth2_token', return_value=verified):
        return client.post(CONFIRM, headers=HEADERS, json=body)


def test_public_page_and_script_from_cloud_static_mount(client):
    canonical = client.get('/delete-account')
    assert canonical.status_code == 200
    assert 'Ustoz jurnalist' in canonical.text
    response = client.get('/delete-account.html')
    assert response.status_code == 200
    assert 'Ustoz jurnalist' in response.text
    assert '/delete-account.js' in response.text
    assert response.headers['cache-control'] == 'no-store'
    assert response.headers['x-frame-options'] == 'DENY'
    assert "frame-ancestors 'none'" in response.headers['content-security-policy']
    assert client.head('/delete-account.html').status_code == 200
    assert client.get('/delete-account.js').status_code == 200
    assert '/delete-account.html' in client.get('/privacy.html').text
    policy = client.get('/privacy-policy')
    assert policy.status_code == 200
    assert 'Ustoz Jurnalist' in policy.text
    assert '/delete-account' in policy.text
    assert 'English' in policy.text
    assert client.head('/privacy-policy').status_code == 200
    assert client.get(CONFIRM).status_code == 404  # The static mount handles unmatched GETs.
    assert client.get('/ready').status_code == 200
    assert client.delete('/v1/me').status_code == 401


def test_web_deletes_only_google_owner_and_revokes_sessions(client):
    target, target_auth = login(client, 'target')
    _, second_target_auth = login(client, 'target')
    other, other_auth = login(client, 'other')
    for auth in (target_auth, other_auth):
        snapshot = {'base_revision': 0, 'mutation_id': 'synthetic-mutation-01',
                    'snapshot': {'schemaVersion': 1, 'cv': {'name': 'test'}}}
        assert client.put('/v1/sync', headers=auth, json=snapshot).status_code == 200
        message = {'client_id': 'synthetic-message-01', 'body': 'Synthetic message'}
        assert client.post('/v1/community/messages', headers=auth, json=message).status_code in (200, 201)

    proof = challenge(client)
    cookie = client.cookies.get(COOKIE)
    response = confirm(client, proof, 'target')
    assert response.status_code == 204
    assert client.get('/v1/me', headers=target_auth).status_code == 401
    assert client.get('/v1/me', headers=second_target_auth).status_code == 401
    assert client.get('/v1/me', headers=other_auth).status_code == 200
    assert client.get('/v1/sync', headers=other_auth).json()['snapshot']['cv']['name'] == 'test'

    with Session(client.app.state.engine) as session:
        assert session.get(User, target) is None
        assert session.get(User, other) is not None
        for model in (Identity, UserSession, CVData, Learning, Results, SyncRecord, Profile, ChatMessage):
            assert session.scalar(select(func.count()).select_from(model).where(model.user_id == target)) == 0
            assert session.scalar(select(func.count()).select_from(model).where(model.user_id == other)) == 1

    # A previously used proof must not delete a subsequently recreated account.
    _, recreated_auth = login(client, 'target')
    client.cookies.set(COOKIE, cookie)
    assert confirm(client, proof, 'target').status_code == 401
    assert client.get('/v1/me', headers=recreated_auth).status_code == 200


def test_missing_origin_cookie_confirmation_and_unlinked_account_are_safe(client):
    _, auth = login(client, 'target')
    assert client.post(CHALLENGE, headers={'Origin': 'https://untrusted.test'}).status_code == 403
    proof = challenge(client)
    body = {'challenge_id': proof['challenge_id'], 'id_token': 'synthetic-deletion-token'}
    assert client.post(CONFIRM, headers=HEADERS, json={**body, 'confirm': False}).status_code == 400
    assert client.post(CONFIRM, json={**body, 'confirm': True}).status_code == 403
    assert client.post(CONFIRM, headers=HEADERS, json={**body, 'confirm': True, 'user_id': 'other'}).status_code == 400
    assert confirm(client, proof, 'no-account').status_code == 404
    proof = challenge(client)
    client.cookies.clear()
    assert confirm(client, proof, 'target').status_code == 401
    assert client.get('/v1/me', headers=auth).status_code == 200
    with Session(client.app.state.engine) as session:
        assert session.scalar(select(func.count()).select_from(User)) == 1
        assert session.scalar(select(func.count()).select_from(UserSession)) == 1


@pytest.mark.parametrize('claim,value', [('nonce', 'another-nonce'), ('aud', 'another-client'),
                                          ('iss', 'https://untrusted.test'), ('exp', 0)])
def test_mismatched_signed_claims_never_delete(client, claim, value):
    _, auth = login(client, 'target')
    proof = challenge(client)
    response = confirm(client, proof, 'target', **{claim: value})
    assert response.status_code == 401
    assert 'synthetic-deletion-token' not in response.text
    assert client.get('/v1/me', headers=auth).status_code == 200
