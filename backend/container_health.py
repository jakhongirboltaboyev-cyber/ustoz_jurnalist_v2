"""Internal health probe; no secrets or certificate bypasses."""
import os
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

if __name__ == '__main__':
    try:
        host = urlsplit(os.environ['TELEGRAM_MINI_APP_URL']).netloc
        request = Request('http://127.0.0.1:'+os.environ.get('PORT','10000')+'/ready',
                          headers={'Host':host})
        with urlopen(request,timeout=8) as response:
            code = response.status
    except Exception:
        raise SystemExit(1) from None
    raise SystemExit(0 if code == 200 else 1)
