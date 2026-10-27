"""Read-only Neon inspection. No dotenv, DSN passwords, restore, migration or DDL."""
import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import re
from zoneinfo import ZoneInfo
import certifi
import psycopg
from psycopg import sql


def connection_options(env):
    host = env.get('NEON_DIRECT_HOST', '').strip()
    if not re.fullmatch(r'[A-Za-z0-9.-]+\.neon\.tech', host) or '-pooler.' in host:
        raise ValueError('Neon Direct host required; connection pooling must be off')
    if not env.get('NEON_DATABASE') or not env.get('NEON_USER') or not env.get('NEON_PASSWORD'):
        raise ValueError('NEON_DATABASE, NEON_USER and NEON_PASSWORD environment variables required')
    try:
        port = int(env.get('NEON_PORT', '5432'))
        if not 1 <= port <= 65535: raise ValueError()
    except ValueError:
        raise ValueError('Invalid Neon port') from None
    return {'host':host,'port':port,'dbname':env['NEON_DATABASE'],
            'user':env['NEON_USER'],'password':env['NEON_PASSWORD'],
            'sslmode':'verify-full','channel_binding':'require','sslrootcert':env.get('NEON_SSLROOTCERT') or certifi.where(),
            'connect_timeout':10,
            'options':'-c default_transaction_read_only=on -c row_security=off -c statement_timeout=30000 -c lock_timeout=5000'}


def inspect_neon(env=None):
    # Password is read exclusively from this process environment, never a file/URL.
    options = connection_options(os.environ if env is None else env)
    with psycopg.connect(**options) as connection:
        connection.execute('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY')
        if connection.execute('SHOW transaction_read_only').fetchone()[0] != 'on':
            raise RuntimeError('Read-only transaction was not established')
        version = connection.execute('SHOW server_version').fetchone()[0]
        number = int(connection.execute('SHOW server_version_num').fetchone()[0])
        encoding = connection.execute('SHOW server_encoding').fetchone()[0]
        tables = connection.execute("SELECT tablename FROM pg_tables WHERE schemaname='public' ORDER BY tablename").fetchall()
        counts = {}
        for (name,) in tables:
            count = connection.execute(sql.SQL('SELECT count(*) FROM {}.{}').format(
                sql.Identifier('public'),sql.Identifier(name))).fetchone()[0]
            counts[name] = count
        connection.rollback()
    return {'checked_at':datetime.now(ZoneInfo('Asia/Tashkent')).isoformat(),
            'target':'Neon Direct','server_version':version,'server_version_num':number,
            'server_encoding':encoding,'transaction_read_only':True,'tables':counts,
            'table_count':len(counts),'total_rows':sum(counts.values()),'data_written':False}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--report-dir',type=Path,default=Path.home()/'Documents/ustoz_jurnalist_backups/neon_preflight_reports')
    args = parser.parse_args()
    try:
        report = inspect_neon()
        args.report_dir.mkdir(parents=True,exist_ok=True,mode=0o700)
        path = args.report_dir/('neon-readonly-'+datetime.now().strftime('%Y%m%d_%H%M%S_%f')+'.json')
        fd = os.open(path,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
        with os.fdopen(fd,'w') as stream:
            json.dump(report,stream,indent=2,ensure_ascii=False)
        print('Neon read-only check passed. PostgreSQL:',report['server_version'])
        print('Tables:',report['table_count'],'Rows:',report['total_rows'])
        print('No data was written. Redacted report:',path)
    except ValueError:
        raise SystemExit('Neon Direct environment settings are missing or invalid. No connection details displayed.') from None
    except Exception:
        raise SystemExit('Neon read-only check failed. Check network, Direct host, credentials and TLS; private details suppressed. No restore or migration was run.') from None
