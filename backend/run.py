"""Local HTTPS runner; never enable access logs or bind the DB publicly."""
from pathlib import Path
import os
from dotenv import load_dotenv
import uvicorn
from backend.app import create_app

ROOT = Path(__file__).resolve().parent
load_dotenv(ROOT / '.env')
load_dotenv(ROOT / 'telegram.env')
PRIVATE = Path.home() / 'Library/Application Support/UstozJurnalistServer'
if __name__ == '__main__':
    uvicorn.run(create_app(), host='127.0.0.1', port=8443,
                ssl_keyfile=str(PRIVATE/'tls/server.key'),
                ssl_certfile=str(PRIVATE/'tls/server.crt'),
                access_log=False, proxy_headers=False)
