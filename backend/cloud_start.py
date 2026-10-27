"""Container runner only. Local backend.run remains unchanged."""
import ipaddress
import os
import uvicorn


def server_options(env=None):
    env = os.environ if env is None else env
    try:
        port = int(env.get('PORT', '10000'))
    except ValueError:
        raise ValueError('Invalid PORT') from None
    if not 1024 <= port <= 65535:
        raise ValueError('Invalid PORT')
    trusted = env.get('FORWARDED_ALLOW_IPS', '')
    if not trusted:
        raise ValueError('Explicit trusted proxy configuration required')
    if trusted == '*':
        if env.get('RENDER') != 'true':
            raise ValueError('Wildcard proxy trust is restricted to Render isolated ingress')
    else:
        for value in trusted.split(','):
            try:
                ipaddress.ip_network(value.strip(), strict=False)
            except ValueError:
                raise ValueError('Invalid trusted proxy network') from None
    return {'host': '0.0.0.0', 'port': port, 'proxy_headers': True,
            'forwarded_allow_ips': trusted, 'access_log': False, 'workers': 1}


if __name__ == '__main__':
    try:
        options = server_options()
    except ValueError as error:
        raise SystemExit(str(error)) from None
    uvicorn.run('backend.cloud:create_app', factory=True, **options)
