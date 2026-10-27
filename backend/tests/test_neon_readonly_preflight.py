import pytest
from backend.neon_readonly_preflight import connection_options, inspect_neon


def settings():
    return {'NEON_DIRECT_HOST':'ep-test.example.neon.tech','NEON_DATABASE':'synthetic',
            'NEON_USER':'synthetic','NEON_PASSWORD':'synthetic-password-only'}


def test_direct_env_uses_verified_tls_and_readonly_options():
    value=connection_options(settings())
    assert value['password']=='synthetic-password-only'
    assert value['sslmode']=='verify-full'
    assert value['channel_binding']=='require'
    assert 'default_transaction_read_only=on' in value['options']
    assert value['connect_timeout']==10
    assert 'row_security=off' in value['options']


@pytest.mark.parametrize('host',['ep-test-pooler.example.neon.tech',
 'https://ep-test.example.neon.tech','localhost','ep-test.example.neon.tech/user'])
def test_pooled_or_nondirect_values_rejected(host):
    with pytest.raises(ValueError): connection_options({**settings(),'NEON_DIRECT_HOST':host})


def test_password_required_from_environment_only():
    value=settings();value.pop('NEON_PASSWORD')
    with pytest.raises(ValueError): connection_options(value)


def test_inspection_only_sets_readonly_and_reads_metadata(monkeypatch):
    statements=[]
    class Result:
        def __init__(self,value): self.value=value
        def fetchone(self): return (self.value,)
        def fetchall(self): return self.value
    class Connection:
        def __enter__(self): return self
        def __exit__(self,*args): pass
        def rollback(self): statements.append('ROLLBACK')
        def execute(self,statement):
            statement=statement if isinstance(statement,str) else statement.as_string()
            statements.append(statement)
            if statement=='SHOW transaction_read_only': return Result('on')
            if statement=='SHOW server_version': return Result('18.6')
            if statement=='SHOW server_version_num': return Result('180006')
            if statement=='SHOW server_encoding': return Result('UTF8')
            if 'pg_tables' in statement: return Result([('users',)])
            if 'count(*)' in statement: return Result(3)
            return Result(None)
    monkeypatch.setattr('backend.neon_readonly_preflight.psycopg.connect',lambda **kwargs:Connection())
    report=inspect_neon(settings())
    assert report['tables']=={'users':3} and report['data_written'] is False
    assert all(s.startswith(('SET TRANSACTION','SHOW ','SELECT ','ROLLBACK')) for s in statements)
    assert not any(value in str(report) for value in settings().values())
