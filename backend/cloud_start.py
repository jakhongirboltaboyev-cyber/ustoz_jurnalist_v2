"""Container runner only. Local backend.run remains unchanged."""
import os
import uvicorn
from backend.cloud_transport import transport_mode


def server_options(env=None):
    env = os.environ if env is None else env
    try:
        port = int(env.get('PORT', '10000'))
    except ValueError:
        raise ValueError('Invalid PORT') from None
    if not 1024 <= port <= 65535:
        raise ValueError('Invalid PORT')
    transport_mode(env)  # Validate explicit edge opt-in; never inspect forwarded headers.
    return {'host': '0.0.0.0', 'port': port, 'proxy_headers': False,
            'forwarded_allow_ips': '', 'access_log': False, 'workers': 1}


if __name__ == '__main__':
    try:
        options = server_options()
    except ValueError as error:
        raise SystemExit(str(error)) from None
    uvicorn.run('backend.cloud:create_app', factory=True, **options)
