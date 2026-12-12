from pathlib import Path

import pytest
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.exc import SQLAlchemyError
from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from backend.app import Base
from backend.apple_auth import AppleBase
from backend.webhook_models import WebhookBase
from backend.admin_models import AdminBase
from backend.baseline_models import BaselineBase
from backend.cloud import schema_ready
from backend.cloud_migrate import migrate
from backend.cloud_config import CloudSettings, validate_database_url


def test_empty_upgrade_is_repeatable_and_matches_models(deployment_url):
    migrate(deployment_url,testing=True)
    migrate(deployment_url,testing=True)
    engine=create_engine(deployment_url)
    with engine.connect() as c:
        assert c.execute(text('SELECT version_num FROM alembic_version')).scalar()=='0005_apple_credentials'
        assert compare_metadata(MigrationContext.configure(c),[Base.metadata,WebhookBase.metadata,AdminBase.metadata,AppleBase.metadata])==[]
    engine.dispose()


def test_readiness_requires_session_storage(tmp_path):
    url = f"sqlite:///{tmp_path / 'missing-sessions.sqlite'}"
    migrate(url, testing=True)
    engine = create_engine(url)
    try:
        schema_ready(engine)
        with engine.begin() as connection:
            connection.execute(text('DROP TABLE user_sessions'))
        with pytest.raises(SQLAlchemyError):
            schema_ready(engine)
    finally:
        engine.dispose()


def test_upgrade_from_community_preserves_account_profile(deployment_url):
    engine = create_engine(deployment_url)
    try:
        config = Config(str(Path(__file__).resolve().parents[2] / 'alembic.ini'))
        with engine.begin() as connection:
            config.attributes['connection'] = connection
            command.upgrade(config, '0004_community')
            connection.execute(text("INSERT INTO users(id) VALUES ('upgrade-account-fixture')"))
            connection.execute(text(
                "INSERT INTO profiles(user_id, nickname) VALUES ('upgrade-account-fixture', 'upgrade_fixture')"
            ))

        migrate(deployment_url, testing=True)
        with engine.connect() as connection:
            assert connection.execute(text('SELECT version_num FROM alembic_version')).scalar_one() == '0005_apple_credentials'
            assert connection.execute(text(
                "SELECT nickname FROM profiles WHERE user_id = 'upgrade-account-fixture'"
            )).scalar_one() == 'upgrade_fixture'
        schema_ready(engine)
    finally:
        engine.dispose()


def test_restored_schema_requires_adoption_and_keeps_data(deployment_url):
    engine=create_engine(deployment_url)
    BaselineBase.metadata.create_all(engine)
    with engine.begin() as c:
        c.execute(text("INSERT INTO users(id) VALUES ('preserved-test-user')"))
    with pytest.raises(ValueError,match='adopt-existing'): migrate(deployment_url,testing=True)
    migrate(deployment_url,adopt_existing=True,testing=True)
    with engine.connect() as c:
        assert c.execute(text('SELECT id FROM users')).scalar()=='preserved-test-user'
    engine.dispose()


def test_schema_drift_refuses_baseline_stamp(deployment_url):
    engine=create_engine(deployment_url)
    BaselineBase.metadata.create_all(engine)
    with engine.begin() as c:
        c.execute(text('ALTER TABLE profiles ADD COLUMN unexpected TEXT'))
    with pytest.raises(ValueError,match='schema differs'):
        migrate(deployment_url,adopt_existing=True,testing=True)
    assert 'alembic_version' not in inspect(engine).get_table_names()
    engine.dispose()


@pytest.mark.parametrize('value',['','sqlite:///data.db',
 'postgresql+psycopg://user:synthetic@localhost/test?sslmode=verify-full',
 'postgresql://user:synthetic@db.neon.tech/test?sslmode=verify-full',
 'postgresql+psycopg://user:synthetic@db.neon.tech/test?sslmode=require'])
def test_production_database_config_fails_closed(value):
    with pytest.raises(ValueError) as error: validate_database_url(value)
    assert 'synthetic@' not in str(error.value)


def test_cloud_settings_redact_and_require_independent_secrets():
    value={'DATABASE_URL':'postgresql+psycopg://user:synthetic@db.neon.tech/test?sslmode=verify-full',
           'TELEGRAM_BOT_TOKEN':'123456789:synthetic-test-token-never-a-real-bot',
           'TELEGRAM_WEBHOOK_SECRET':'synthetic_webhook_secret_for_tests_only_12345',
           'TELEGRAM_MINI_APP_URL':'https://app.test/'}
    settings=CloudSettings.from_environ(value)
    assert value['TELEGRAM_BOT_TOKEN'] not in repr(settings)
    assert value['DATABASE_URL'] not in repr(settings)
    assert value['TELEGRAM_WEBHOOK_SECRET'] not in repr(settings)
    with pytest.raises(ValueError):
        CloudSettings.from_environ({**value,'TELEGRAM_WEBHOOK_SECRET':'short'})


def test_unrelated_nonempty_database_is_not_modified(deployment_url):
    engine=create_engine(deployment_url)
    with engine.begin() as c:
        c.execute(text('CREATE TABLE unrelated_data (value TEXT)'))
    with pytest.raises(ValueError,match='Nonempty unknown'):
        migrate(deployment_url,testing=True)
    assert inspect(engine).get_table_names()==['unrelated_data']
    engine.dispose()


def test_test_database_url_is_redacted_in_failure_repr(deployment_url):
    assert repr(deployment_url)=='[database URL redacted]'
