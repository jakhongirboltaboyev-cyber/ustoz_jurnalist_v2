from sqlalchemy import create_engine,text
from backend.cloud import schema_ready
import pytest

@pytest.mark.parametrize('revision',['0002_webhook','0003_account_admin'])
def test_bridge_accepts_both_additive_schemas(tmp_path,revision):
    engine=create_engine('sqlite:///'+str(tmp_path/'bridge.db'))
    with engine.begin() as c:
        c.execute(text('CREATE TABLE alembic_version(version_num TEXT)'))
        c.execute(text('INSERT INTO alembic_version VALUES (:revision)'),{'revision':revision})
        c.execute(text('CREATE TABLE users(id TEXT)'))
        c.execute(text('CREATE TABLE telegram_updates(update_id INTEGER)'))
    schema_ready(engine)
    with engine.begin() as c:c.execute(text("UPDATE alembic_version SET version_num='unexpected'"))
    with pytest.raises(RuntimeError):schema_ready(engine)
    engine.dispose()
