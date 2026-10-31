import json
import pytest
from sqlalchemy.engine import URL, make_url
from backend.deployment_preflight import inspect_cloud_environment


@pytest.fixture
def cloud_env(tmp_path):
    ca = tmp_path / 'ca.txt'
    ca.write_text('Synthetic test CA marker; not a real TLS verification')
    web = tmp_path / 'web'
    web.mkdir()
    (web/'index.html').write_text('<html></html>')
    (web/'main.dart.js').write_text('// fixture')
    url = URL.create('postgresql+psycopg', username='fixture', password='synthetic-private-value',
                     host='ep-fixture.neon.tech', database='fixture',
                     query={'sslmode':'verify-full', 'sslrootcert':str(ca), 'channel_binding':'require'})
    values = {'DATABASE_URL':url.render_as_string(hide_password=False),
              'TELEGRAM_BOT_TOKEN':str(123456789)+':'+'synthetic_fixture_token_never_a_real_bot',
              'TELEGRAM_WEBHOOK_SECRET':'synthetic_fixture_webhook_secret_123456',
              'TELEGRAM_MINI_APP_URL':'https://fixture.onrender.com/',
              'RENDER_EXTERNAL_URL':'https://fixture.onrender.com',
              'RENDER':'true', 'CLOUD_TRANSPORT_MODE':'render-edge-https',
              'RUN_CLOUD_MIGRATIONS':'0'}
    return values,web


def test_offline_gate_has_no_side_effects_and_no_readiness_claim(cloud_env, monkeypatch):
    values,web=cloud_env
    def forbidden(*args,**kwargs): raise AssertionError('Network or DB mutation not permitted')
    monkeypatch.setattr('socket.socket.connect',forbidden)
    monkeypatch.setattr('sqlalchemy.create_engine',forbidden)
    before=dict(values)
    report=inspect_cloud_environment(values,web_root=web)
    assert report['status']=='configuration_valid'
    assert report['network_checked'] is False
    assert report['database_ready_verified'] is False
    assert report['deployment_performed'] is False
    assert values==before
    text=json.dumps(report)
    for key in ['DATABASE_URL','TELEGRAM_BOT_TOKEN','TELEGRAM_WEBHOOK_SECRET']:
        assert values[key] not in text
    assert 'synthetic-private-value' not in text


@pytest.mark.parametrize('key,value,code',[
    ('TELEGRAM_MINI_APP_URL','https://fixture.trycloudflare.com/','TEMPORARY_MINI_APP_ORIGIN_NOT_FOR_CLOUD'),
    ('RENDER_EXTERNAL_URL','https://another.onrender.com','RENDER_PUBLIC_ORIGIN_MISMATCH'),
    ('TELEGRAM_MINI_APP_URL','http://fixture.onrender.com/','CLOUD_SETTINGS_INVALID'),
    ('TELEGRAM_WEBHOOK_SECRET','short','CLOUD_SETTINGS_INVALID'),
    ('CLOUD_TRANSPORT_MODE','direct-https','EXPLICIT_RENDER_EDGE_MODE_REQUIRED'),
    ('RENDER','false','EXPLICIT_RENDER_EDGE_MODE_REQUIRED'),
    ('PORT','not-an-integer','CLOUD_RUNNER_INVALID'),
    ('RUN_CLOUD_MIGRATIONS','unexpected','INVALID_MIGRATION_START_MODE'),
])
def test_config_failures_are_fixed_codes_without_secret_values(cloud_env,key,value,code):
    values,web=cloud_env
    values[key]=value
    report=inspect_cloud_environment(values,web_root=web)
    assert code in report['errors']
    assert report['status']=='blocked'


def test_unreadable_or_missing_ca_blocks_without_weakening_tls(cloud_env):
    values,web=cloud_env
    url=make_url(values['DATABASE_URL'])
    values['DATABASE_URL']=url.set(query={**url.query,'sslrootcert':'/missing/ca.crt'}).render_as_string(hide_password=False)
    assert 'EXPLICIT_READABLE_DATABASE_CA_REQUIRED' in inspect_cloud_environment(values,web_root=web)['errors']


def test_migration_matches_direct_target_but_runtime_may_be_pooled(cloud_env):
    values,web=cloud_env
    direct=make_url(values['DATABASE_URL'])
    values['MIGRATION_DATABASE_URL']=values['DATABASE_URL']
    values['DATABASE_URL']=direct.set(host='ep-fixture-pooler.neon.tech').render_as_string(hide_password=False)
    assert inspect_cloud_environment(values,web_root=web)['errors']==[]
    values['MIGRATION_DATABASE_URL']=values['DATABASE_URL']
    assert 'MIGRATION_REQUIRES_DIRECT_ENDPOINT' in inspect_cloud_environment(values,web_root=web)['errors']


def test_migration_other_database_is_rejected(cloud_env):
    values,web=cloud_env
    values['MIGRATION_DATABASE_URL']=make_url(values['DATABASE_URL']).set(database='another').render_as_string(hide_password=False)
    assert 'RUNTIME_MIGRATION_TARGET_MISMATCH' in inspect_cloud_environment(values,web_root=web)['errors']


def test_missing_frontend_and_auto_migration_are_reported(cloud_env):
    values,web=cloud_env
    (web/'main.dart.js').unlink()
    values['RUN_CLOUD_MIGRATIONS']='1'
    values['FORWARDED_ALLOW_IPS']='*'
    report=inspect_cloud_environment(values,web_root=web)
    assert 'COMPILED_FLUTTER_WEB_REQUIRED' in report['errors']
    assert 'AUTOMATIC_MIGRATION_REQUIRES_SEPARATE_APPROVAL' in report['warnings']
    assert 'FORWARDED_ALLOW_IPS_IGNORED_BY_EXISTING_RUNNER' in report['warnings']
