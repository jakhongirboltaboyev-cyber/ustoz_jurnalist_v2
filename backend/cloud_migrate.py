"""Explicit Neon migration target. Never reads dotenv or local DATABASE_URL.
Existing restored schemas are compared before an optional baseline stamp.
"""
import argparse
import os
from pathlib import Path
from alembic import command
from alembic.config import Config
from alembic.autogenerate import compare_metadata
from alembic.migration import MigrationContext
from sqlalchemy import create_engine, inspect, text
from backend.app import Base
from backend.webhook_models import WebhookBase
from backend.admin_models import AdminBase
from backend.apple_auth import AppleBase
from backend.baseline_models import BaselineBase
from backend.cloud_config import validate_database_url


def migrate(url, *, adopt_existing=False, testing=False):
    if not testing:
        validate_database_url(url)
    engine = create_engine(url, hide_parameters=True)
    try:
        with engine.connect() as connection:
            if connection.dialect.name == 'postgresql':
                connection.execute(text('SELECT pg_advisory_lock(728134021)'))
                connection.commit()
            try:
                config = Config(str(Path(__file__).resolve().parent.parent/'alembic.ini'))
                config.attributes['connection'] = connection
                tables = set(inspect(connection).get_table_names())
                account_tables = set(BaselineBase.metadata.tables)
                if tables and 'alembic_version' not in tables and not tables & account_tables:
                    raise ValueError('Nonempty unknown target; no schema changes applied')
                if 'alembic_version' not in tables and tables & account_tables:
                    if not adopt_existing:
                        raise ValueError('Restored schema detected; explicit validated --adopt-existing required')
                    if tables != account_tables:
                        raise ValueError('Unexpected tables in restored baseline; no stamp applied')
                    differences = compare_metadata(MigrationContext.configure(connection,
                        opts={'compare_type':True}), BaselineBase.metadata)
                    if differences:
                        raise ValueError('Restored baseline schema differs; no stamp applied')
                    command.stamp(config,'0001_accounts')
                connection.commit()
                command.upgrade(config,'head')
                differences = compare_metadata(MigrationContext.configure(connection,
                    opts={'compare_type':True}), [Base.metadata, WebhookBase.metadata, AdminBase.metadata, AppleBase.metadata])
                if differences:
                    raise ValueError('Cloud schema validation failed')
                connection.commit()
            finally:
                if connection.dialect.name == 'postgresql':
                    connection.rollback()
                    connection.execute(text('SELECT pg_advisory_unlock(728134021)'))
                    connection.commit()
    finally:
        engine.dispose()


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--adopt-existing',action='store_true')
    args = parser.parse_args()
    try:
        target = os.environ.get('MIGRATION_DATABASE_URL','')
        if not target:
            raise ValueError('Explicit MIGRATION_DATABASE_URL required; local files are never loaded')
        from sqlalchemy.engine import make_url
        if '-pooler.' in (make_url(target).host or ''):
            raise ValueError('Use a direct unpooled Neon migration connection')
        migrate(target,adopt_existing=args.adopt_existing)
    except Exception:
        raise SystemExit('Migration failed; private connection details suppressed. Check target, schema and adoption prerequisites.') from None
    print('Cloud schema upgraded and verified; no local configuration changed.')
