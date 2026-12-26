"""Deployment policy, never inferred from client-controlled HTTP headers."""
import ipaddress
import re
from urllib.parse import urlsplit, urlunsplit, urljoin
from starlette.responses import Response

MINI_PAGES_URL = 'https://ustoz-jurnalist-mini.pages.dev/'
DIRECT_HTTPS = 'direct-https'
RENDER_EDGE = 'render-edge-https'


def transport_mode(env):
    mode = env.get('CLOUD_TRANSPORT_MODE', DIRECT_HTTPS)
    if mode not in (DIRECT_HTTPS, RENDER_EDGE):
        raise ValueError('Invalid CLOUD_TRANSPORT_MODE')
    if mode == RENDER_EDGE and env.get('RENDER') != 'true':
        raise ValueError('render-edge-https requires the Render deployment environment')
    return mode


def public_origin(value):
    """A canonical HTTPS DNS origin; no userinfo, wildcard, path or alternate port."""
    try:
        if not isinstance(value, str) or any(c.isspace() or ord(c) < 32 for c in value):
            raise ValueError()
        uri = urlsplit(value)
        host = uri.hostname or ''
        if (uri.scheme != 'https' or uri.username is not None or uri.password is not None
                or not host or uri.path not in ('', '/') or uri.query or uri.fragment
                or '?' in value or '#' in value or '\\' in value or uri.port not in (None, 443)
                or uri.netloc.lower() not in (host, host + ':443')
                or '*' in host or host.endswith('.') or '.' not in host
                or host.endswith('.local')):
            raise ValueError()
        try:
            ipaddress.ip_address(host)
        except ValueError:
            pass
        else:
            raise ValueError()
        labels = host.split('.')
        if any(not re.fullmatch(r'[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?', label) for label in labels):
            raise ValueError()
        if len(host) > 253:
            raise ValueError()
        return 'https://' + host
    except (ValueError, TypeError):
        raise ValueError('A fixed public HTTPS DNS origin is required') from None


class CloudTransportMiddleware:
    """Discard forwarding claims; make redirects use only the configured origin.

    Render edge mode relies on Render's TLS/HTTP redirect and network isolation.
    It does not cryptographically prove the transport of an individual request.
    Scope scheme and client remain the raw backend connection's values.
    """
    def __init__(self, app, *, origin, mode):
        self.app = app
        self.origin = public_origin(origin)
        self.mode = mode

    async def __call__(self, scope, receive, send):
        if scope['type'] not in ('http', 'websocket'):
            return await self.app(scope, receive, send)
        if sum(key.lower() == b'host' for key, _ in scope.get('headers', [])) != 1:
            if scope['type'] == 'websocket':
                return await send({'type': 'websocket.close', 'code': 1008})
            return await Response('Invalid host header', status_code=400)(scope, receive, send)
        scope = dict(scope)
        scope['headers'] = [
            (key, value) for key, value in scope.get('headers', [])
            if not (key.lower().startswith(b'x-forwarded-')
                    or key.lower() in (b'forwarded', b'x-real-ip'))
        ]

        async def send_public(message):
            if message['type'] == 'http.response.start':
                message = dict(message)
                headers = []
                for key, value in message.get('headers', []):
                    if key.lower() == b'location':
                        if (scope.get('path') in ('/', '/index.html')
                                and value == MINI_PAGES_URL.encode('ascii')):
                            headers.append((key, value))
                            continue
                        # Always discard any request-derived scheme/authority.
                        target = urlsplit(urljoin(self.origin + '/', value.decode('latin-1')))
                        value = (self.origin + urlunsplit(('', '', target.path or '/',
                                                         target.query, target.fragment))).encode('latin-1')
                    if key.lower() != b'strict-transport-security':
                        headers.append((key, value))
                if self.mode == RENDER_EDGE or scope.get('scheme') in ('https', 'wss'):
                    headers.append((b'strict-transport-security', b'max-age=31536000'))
                message['headers'] = headers
            await send(message)

        await self.app(scope, receive, send_public)
