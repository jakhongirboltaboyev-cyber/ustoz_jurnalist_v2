"""Dump/restore through pg_service-style environment, never argv credentials."""
import argparse
import os
from pathlib import Path
import subprocess
from urllib.parse import urlparse, unquote
from dotenv import dotenv_values

p=argparse.ArgumentParser()
p.add_argument('action',choices=['backup','restore'])
p.add_argument('file',type=Path)
p.add_argument('--confirm-replace',action='store_true')
a=p.parse_args()
config=dotenv_values(Path(__file__).with_name('.env'))
u=urlparse(config['DATABASE_URL'].replace('postgresql+psycopg://','postgresql://',1))
env=os.environ.copy();env.update(PGHOST=u.hostname,PGPORT=str(u.port or 5432),PGUSER=unquote(u.username),PGPASSWORD=unquote(u.password),PGDATABASE=u.path.lstrip('/'))
bin=Path.home()/'Applications/Postgres.app/Contents/Versions/latest/bin'
if a.action=='backup':
    if a.file.exists():raise SystemExit('Existing backup will not be overwritten')
    a.file.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run([str(bin/'pg_dump'),'--format=custom','--file',str(a.file)],env=env,check=True)
    a.file.chmod(0o600)
    subprocess.run([str(bin/'pg_restore'),'--list',str(a.file)],env=env,check=True,stdout=subprocess.DEVNULL)
    print('Backup verified')
else:
    if not a.confirm_replace:raise SystemExit('Explicit --confirm-replace is required; back up the current database first')
    subprocess.run([str(bin/'pg_restore'),'--clean','--if-exists','--single-transaction','--dbname',env['PGDATABASE'],str(a.file)],env=env,check=True)
    print('Restore complete')
