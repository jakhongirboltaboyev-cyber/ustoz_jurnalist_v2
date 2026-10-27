"""Isolated deployment databases. Never reset a source or production database."""
import os
import uuid
import pytest
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url


class PrivateURL(str):
    def __repr__(self):
        return '[database URL redacted]'


@pytest.fixture
def deployment_url(tmp_path):
    target = os.environ.get('DEPLOYMENT_TEST_DATABASE_URL')
    if not target:
        yield PrivateURL('sqlite:///'+str(tmp_path/'cloud.db'))
        return
    url = make_url(target)
    assert url.drivername == 'postgresql+psycopg'
    assert url.database.endswith('_test'), 'Only a dedicated *_test database is permitted'
    schema = 'deploy_test_'+uuid.uuid4().hex
    engine = create_engine(url, hide_parameters=True)
    with engine.begin() as connection:
        connection.execute(text('CREATE SCHEMA '+schema))
    scoped = url.update_query_dict({'options':'-csearch_path='+schema})
    try:
        yield PrivateURL(scoped.render_as_string(hide_password=False))
    finally:
        with engine.begin() as connection:
            connection.execute(text('DROP SCHEMA '+schema+' CASCADE'))
        engine.dispose()
