"""Local HTTPS runner; never enable access logs or bind the DB publicly."""
from pathlib import Path
import os
from dotenv import load_dotenv
import uvicorn
from backend.app import create_app
from backend.cloud import schema_ready

ROOT = Path(__file__).resolve().parent
load_dotenv(ROOT / '.env')
load_dotenv(ROOT / 'telegram.env')
PRIVATE = Path.home() / 'Library/Application Support/UstozJurnalistServer'
if __name__ == '__main__':
    port = int(os.environ.get('USTOZ_SERVER_PORT', '8443'))
    if not 1024 <= port <= 65535:
        raise SystemExit('USTOZ_SERVER_PORT must be between 1024 and 65535')
    app = create_app(bootstrap=False)
    try:
        schema_ready(app.state.engine)
    except Exception:
        app.state.engine.dispose()
        raise SystemExit('Local database unavailable or explicit Alembic migration required') from None
    uvicorn.run(app, host='127.0.0.1', port=port,
                ssl_keyfile=str(PRIVATE/'tls/server.key'),
                ssl_certfile=str(PRIVATE/'tls/server.crt'),
                access_log=False, proxy_headers=False)
