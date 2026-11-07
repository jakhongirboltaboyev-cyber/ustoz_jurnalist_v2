"""Bounded, allowlisted metadata lookup. No arbitrary-page or image scraping."""
import ipaddress
import json
import socket
import time
from urllib.parse import urlencode, urlsplit
import requests

MAX_PREVIEW_BYTES = 65536

def platform_for(url):
    h = (urlsplit(url).hostname or '').lower()
    return 'YouTube' if h in ('youtube.com','www.youtube.com','m.youtube.com','youtu.be') else 'Instagram' if h in ('instagram.com','www.instagram.com') else 'Telegram'

def preview_url(url):
    from backend.release_features import public_url
    public_url(url)
    host=(urlsplit(url).hostname or '').lower()
    if host not in {'youtube.com','www.youtube.com','m.youtube.com','youtu.be','instagram.com','www.instagram.com','t.me'}:
        raise ValueError('Unsupported preview host')
    result={'source_url':url,'target_url':url,'title':'','summary':'','image_url':'','platform':platform_for(url),'manual_required':True}
    # Instagram's public oEmbed needs a provider agreement/token. Telegram has
    # no dependable unrestricted metadata API. Manual input is a first-class path.
    if result['platform']!='YouTube':return result
    try:
        addresses=socket.getaddrinfo('www.youtube.com',443,type=socket.SOCK_STREAM)
        if not addresses or any(not ipaddress.ip_address(a[4][0]).is_global for a in addresses):
            return result
        endpoint='https://www.youtube.com/oembed?'+urlencode({'url':url,'format':'json'})
        deadline=time.monotonic()+6
        with requests.Session() as client:
            client.trust_env=False
            with client.get(endpoint,timeout=(2,4),stream=True,allow_redirects=False) as response:
                # Redirects are rejected, never followed into another network.
                if response.status_code!=200 or 'application/json' not in response.headers.get('content-type',''):return result
                if int(response.headers.get('content-length','0'))>MAX_PREVIEW_BYTES:return result
                data=bytearray()
                for chunk in response.iter_content(1):
                    data.extend(chunk)
                    if len(data)>MAX_PREVIEW_BYTES or time.monotonic()>deadline:return result
                metadata=json.loads(data)
        title=metadata.get('title')
        if not isinstance(title,str) or not title.strip():return result
        image=metadata.get('thumbnail_url','')
        parsed=urlsplit(image) if isinstance(image,str) else None
        if not parsed or parsed.scheme!='https' or parsed.hostname not in ('i.ytimg.com','img.youtube.com') or parsed.username or parsed.port not in (None,443):image=''
        result.update(title=title[:200],summary=str(metadata.get('author_name',''))[:600],image_url=image,manual_required=False)
    except (ValueError,TypeError,KeyError,requests.RequestException,OSError):
        pass  # Never echo a URL/token/response body into logs or errors.
    return result
