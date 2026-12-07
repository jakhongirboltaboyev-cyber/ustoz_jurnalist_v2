"""One-time Superadmin Bootstrap CLI.
Never logs secrets, tokens, or credentials.
"""
import argparse
import hashlib
import os
import time
import uuid
from sqlalchemy import create_engine, select, text
from sqlalchemy.orm import Session
from backend.app import Base, User, Identity
from backend.admin_models import AdminBase, UserRole, AdminAudit
from backend.cloud_config import validate_database_url


def bootstrap_superadmin(database_url: str, user_id: str, *, force: bool = False, testing: bool = False):
    if not testing:
        validate_database_url(database_url)
    engine = create_engine(database_url, hide_parameters=True)
    try:
        with Session(engine) as session:
            # Check user exists
            user = session.get(User, user_id)
            if user is None:
                raise ValueError('User does not exist')
            if not testing:
                expected = os.environ.get('USTOZ_OWNER_GOOGLE_SUB', '')
                identity = session.scalar(select(Identity).where(
                    Identity.user_id == user_id,
                    Identity.provider == 'google',
                    Identity.subject == expected)) if expected else None
                evidence = session.scalars(select(AdminAudit).where(AdminAudit.actor_user_id == user_id,
                    AdminAudit.action == 'owner_google_verified', AdminAudit.target_id == user_id)).all()
                if identity is None or not any((row.metadata_redacted or {}).get('google_subject_sha256') == hashlib.sha256(expected.encode()).hexdigest() for row in evidence):
                    raise ValueError('Verified owner Google identity evidence and explicit subject configuration required')
                if force:
                    raise ValueError('Production owner bootstrap cannot override an existing owner')
            # Check existing superadmins
            existing_superadmins = session.scalars(
                select(UserRole).where(UserRole.role == 'superadmin')
            ).all()
            if existing_superadmins and not force:
                raise ValueError('Superadmin already exists; bootstrap is a one-time operation')
            existing_role = session.scalar(
                select(UserRole).where(UserRole.user_id == user_id, UserRole.role == 'superadmin')
            )
            now = int(time.time())
            if existing_role is None:
                session.add(UserRole(user_id=user_id, role='superadmin', granted_by='bootstrap_cli', granted_at=now))
            audit = AdminAudit(
                id=str(uuid.uuid4()),
                actor_user_id='bootstrap_cli',
                action='superadmin_bootstrap',
                target_type='user',
                target_id=user_id,
                occurred_at=now,
                metadata_redacted={'forced': force}
            )
            session.add(audit)
            session.commit()
    finally:
        engine.dispose()
    print('Superadmin role successfully granted; private details suppressed.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='Safe one-time superadmin bootstrap')
    parser.add_argument('--user-id', required=True, help='Canonical 36-char user UUID')
    parser.add_argument('--force', action='store_true', help='Allow bootstrap even if superadmin exists')
    args = parser.parse_args()
    db_url = os.environ.get('MIGRATION_DATABASE_URL') or os.environ.get('DATABASE_URL', '')
    if not db_url:
        raise SystemExit('DATABASE_URL or MIGRATION_DATABASE_URL environment variable is required.')
    try:
        bootstrap_superadmin(db_url, args.user_id, force=args.force)
    except Exception:
        raise SystemExit('Bootstrap failed; private connection details suppressed') from None

