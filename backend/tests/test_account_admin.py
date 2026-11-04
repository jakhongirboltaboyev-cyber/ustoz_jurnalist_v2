"""Comprehensive tests for Account Linking and Backend Admin RBAC."""
import hashlib
import hmac
import json
import os
import time
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from backend.app import Base, create_app
from backend.admin_models import AdminBase, UserRole, AdminAudit, AdminContent
from backend.admin_bootstrap import bootstrap_superadmin


TOKEN = '123456789:test-bot-token-for-admin-tests'


def tg_launch(uid=12345, auth_date=None):
    auth_date = int(time.time()) if auth_date is None else auth_date
    user = json.dumps({'id': uid, 'first_name': 'Test', 'is_bot': False}, separators=(',', ':'))
    check = f'auth_date={auth_date}\nuser={user}'
    secret = hmac.new(b'WebAppData', TOKEN.encode(), hashlib.sha256).digest()
    sig = hmac.new(secret, check.encode(), hashlib.sha256).hexdigest()
    return f'user={user}&auth_date={auth_date}&hash={sig}'


@pytest.fixture
def app_and_db(tmp_path):
    def verify(token, aud):
        if token.startswith('invalid'):
            raise ValueError('Invalid token')
        # Sub is token
        return {'sub': token, 'aud': aud, 'picture': 'https://lh3.googleusercontent.com/photo'}

    db_path = str(tmp_path / 'account_admin_test.db')
    url = f'sqlite:///{db_path}'
    engine = create_engine(url)
    Base.metadata.create_all(engine)
    AdminBase.metadata.create_all(engine)
    engine.dispose()

    app = create_app(url, 'test-aud', verify, testing=True, telegram_token=TOKEN, bootstrap=False)
    with TestClient(app, base_url='https://testserver') as client:
        yield client, url


def login_google(client, sub='google-sub-1'):
    r = client.post('/v1/auth/google', json={'id_token': sub})
    assert r.status_code == 200
    data = r.json()
    return data['user_id'], {'Authorization': f'Bearer {data["session_token"]}'}


def login_telegram(client, uid=12345):
    r = client.post('/v1/auth/telegram', json={'init_data': tg_launch(uid=uid)})
    assert r.status_code == 200
    data = r.json()
    return data['user_id'], {'Authorization': f'Bearer {data["session_token"]}'}


def test_identities_and_linking(app_and_db):
    client, url = app_and_db
    uid1, h1 = login_google(client, 'google-user-1')

    # Initial identities
    r = client.get('/v1/me/identities', headers=h1)
    assert r.status_code == 200
    identities = r.json()['identities']
    assert len(identities) == 1
    assert identities[0]['provider'] == 'google'

    # Link Telegram explicitly
    link_r = client.post('/v1/auth/link/telegram', headers=h1, json={'init_data': tg_launch(uid=99999)})
    assert link_r.status_code == 200
    assert link_r.json()['status'] == 'linked'

    # Verify both identities present
    r = client.get('/v1/me/identities', headers=h1)
    providers = [i['provider'] for i in r.json()['identities']]
    assert 'google' in providers and 'telegram' in providers

    # Linking already linked telegram to same account is idempotent
    link_again = client.post('/v1/auth/link/telegram', headers=h1, json={'init_data': tg_launch(uid=99999)})
    assert link_again.status_code == 200
    assert link_again.json()['status'] == 'already_linked'

    # Another user trying to link the SAME telegram gets 409 Conflict
    uid2, h2 = login_google(client, 'google-user-2')
    conflict_r = client.post('/v1/auth/link/telegram', headers=h2, json={'init_data': tg_launch(uid=99999)})
    assert conflict_r.status_code == 409
    assert 'boshqa profilga' in conflict_r.json()['detail']


def test_cannot_unlink_last_identity(app_and_db):
    client, url = app_and_db
    uid, h = login_google(client, 'google-sole-user')

    # Cannot unlink the only identity
    r = client.delete('/v1/auth/link/google', headers=h)
    assert r.status_code == 400
    assert 'Oxirgi' in r.json()['detail']

    # Link telegram
    client.post('/v1/auth/link/telegram', headers=h, json={'init_data': tg_launch(uid=88888)})

    # Now unlinking google succeeds
    r_unlink = client.delete('/v1/auth/link/google', headers=h)
    assert r_unlink.status_code == 204

    # Remaining identity is telegram
    r_ids = client.get('/v1/me/identities', headers=h)
    assert len(r_ids.json()['identities']) == 1
    assert r_ids.json()['identities'][0]['provider'] == 'telegram'

    # Now telegram cannot be unlinked because it is the last remaining
    r_fail = client.delete('/v1/auth/link/telegram', headers=h)
    assert r_fail.status_code == 400


def test_admin_rbac_and_403_for_regular_user(app_and_db):
    client, url = app_and_db
    uid, h = login_google(client, 'regular-user')

    # 401 unauthenticated
    assert client.get('/v1/admin/users').status_code == 401
    assert client.get('/v1/admin/stats').status_code == 401

    # 403 regular user
    assert client.get('/v1/admin/users', headers=h).status_code == 403
    assert client.get('/v1/admin/audit', headers=h).status_code == 403
    assert client.get('/v1/admin/stats', headers=h).status_code == 403
    assert client.get('/v1/admin/content', headers=h).status_code == 403
    assert client.post('/v1/admin/roles', headers=h, json={'user_id': uid, 'role': 'admin'}).status_code == 403


def test_superadmin_bootstrap_and_role_management(app_and_db):
    client, url = app_and_db
    super_uid, super_h = login_google(client, 'superadmin-user')
    target_uid, target_h = login_google(client, 'target-user')

    # Bootstrap superadmin CLI
    bootstrap_superadmin(url, super_uid, testing=True)

    # Second bootstrap fails unless forced
    with pytest.raises(ValueError, match='already exists'):
        bootstrap_superadmin(url, super_uid, testing=True)

    # Superadmin can now check account details
    me = client.get('/v1/me/account', headers=super_h).json()
    assert 'superadmin' in me['roles']

    # Superadmin can grant editor role to target
    r = client.post('/v1/admin/roles', headers=super_h, json={'user_id': target_uid, 'role': 'editor'})
    assert r.status_code == 200
    assert r.json()['status'] == 'granted'

    # Target is now editor
    target_account = client.get('/v1/me/account', headers=target_h).json()
    assert 'editor' in target_account['roles']

    # Editor can view content and create draft
    draft_r = client.put('/v1/admin/content/course:admission', headers=target_h,
                         json={'status': 'draft', 'payload': {'title': 'Draft Lesson'}})
    assert draft_r.status_code == 200

    # Editor CANNOT publish (requires admin) -> 403
    publish_fail = client.put('/v1/admin/content/course:admission', headers=target_h,
                              json={'status': 'published', 'payload': {'title': 'Draft Lesson'}})
    assert publish_fail.status_code == 403

    # Superadmin grants admin role to target
    client.post('/v1/admin/roles', headers=super_h, json={'user_id': target_uid, 'role': 'admin'})

    # Now target (now admin) can publish
    publish_ok = client.put('/v1/admin/content/course:admission', headers=target_h,
                            json={'status': 'published', 'payload': {'title': 'Live Lesson'}})
    assert publish_ok.status_code == 200

    # Check stats
    stats = client.get('/v1/admin/stats', headers=target_h).json()
    assert stats['total_users'] >= 2
    assert stats['audit_events'] >= 1


def test_user_blocking_and_immediate_revocation(app_and_db):
    client, url = app_and_db
    admin_uid, admin_h = login_google(client, 'admin-user')
    victim_uid, victim_h = login_google(client, 'victim-user')

    # Bootstrap admin
    bootstrap_superadmin(url, admin_uid, testing=True)

    # Victim is active initially
    assert client.get('/v1/me', headers=victim_h).status_code == 200

    # Admin blocks victim
    block_r = client.post(f'/v1/admin/users/{victim_uid}/status', headers=admin_h,
                          json={'status': 'blocked', 'reason': 'Spam'})
    assert block_r.status_code == 200
    assert block_r.json()['status'] == 'blocked'

    # Victim is immediately forbidden (403)
    assert client.get('/v1/me', headers=victim_h).status_code == 403

    # Admin cannot block themselves
    self_block = client.post(f'/v1/admin/users/{admin_uid}/status', headers=admin_h,
                             json={'status': 'blocked'})
    assert self_block.status_code == 400

    # Audit log contains blocking event
    audit_r = client.get('/v1/admin/audit', headers=admin_h)
    assert audit_r.status_code == 200
    actions = [a['action'] for a in audit_r.json()['items']]
    assert 'user_status_blocked' in actions


def test_editor_cannot_overwrite_published_content_as_draft(app_and_db):
    client, url = app_and_db
    uid, headers = login_google(client, 'editor-security-test')
    engine = create_engine(url)
    from sqlalchemy.orm import Session
    with Session(engine) as session:
        session.add(UserRole(user_id=uid, role='editor', granted_by='fixture'))
        session.add(AdminContent(content_key='protected-lesson', status='published',
                                 payload={'body': 'preserve-original'}, updated_by='fixture'))
        session.commit()
    response = client.put('/v1/admin/content/protected-lesson', headers=headers,
                          json={'status': 'draft', 'payload': {'body': 'replacement'}})
    assert response.status_code == 403
    with Session(engine) as session:
        saved = session.get(AdminContent, 'protected-lesson')
        assert saved.status == 'published'
        assert saved.payload == {'body': 'preserve-original'}
    engine.dispose()


def test_blocked_existing_session_cannot_link_or_admin(app_and_db):
    client, url = app_and_db
    uid, headers = login_google(client, 'blocked-session-test')
    from backend.app import User
    from sqlalchemy.orm import Session
    engine = create_engine(url)
    with Session(engine) as session:
        session.get(User, uid).status = 'blocked'
        session.commit()
    assert client.get('/v1/me/account', headers=headers).status_code == 403
    assert client.post('/v1/auth/link/telegram', headers=headers,
                       json={'init_data': tg_launch(9876)}).status_code == 403
    assert client.get('/v1/admin/users', headers=headers).status_code == 403
    engine.dispose()
