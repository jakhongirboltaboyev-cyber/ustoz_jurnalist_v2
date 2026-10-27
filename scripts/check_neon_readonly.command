#!/bin/zsh
set -eu
project_root="${0:A:h:h}"
cd "$project_root"
# URI is entered only on /dev/tty, never in shell history or dotenv files.
backend/.venv/bin/python - <<'PYTHON'
import getpass,os,subprocess,sys
from urllib.parse import urlsplit,unquote
values=os.environ.copy()
try:
    raw=getpass.getpass('Neon Direct connection string (hidden): ')
    parsed=urlsplit(raw)
    if parsed.scheme not in ('postgresql','postgres') or not parsed.hostname or not parsed.username or not parsed.password or not parsed.path.strip('/'):
        raise ValueError()
    values.update(NEON_DIRECT_HOST=parsed.hostname,NEON_DATABASE=unquote(parsed.path.lstrip('/')),
                  NEON_USER=unquote(parsed.username),NEON_PASSWORD=unquote(parsed.password),
                  NEON_PORT=str(parsed.port or 5432))
    raw=None
    parsed=None
except Exception:
    raise SystemExit('Direct connection format invalid. Private details not displayed.') from None
result=subprocess.run([sys.executable,'-m','backend.neon_readonly_preflight'],env=values)
values.pop('NEON_PASSWORD',None)
raise SystemExit(result.returncode)
PYTHON
