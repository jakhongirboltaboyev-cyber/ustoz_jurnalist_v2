"""Prepare iOS Google callback from real public client IDs; no account access.

Read-only unless --apply is given. Never accepts credentials or changes signing.
"""
import argparse
import base64
import json
import plistlib
import re
from pathlib import Path

CLIENT = re.compile(r"[0-9]+-[A-Za-z0-9_-]+\.apps\.googleusercontent\.com\Z")


def prepare(config, original):
    ios = config.get('GOOGLE_IOS_CLIENT_ID', '')
    web = config.get('GOOGLE_WEB_CLIENT_ID', '')
    if not isinstance(ios, str) or not isinstance(web, str):
        raise ValueError('Client IDs must be public strings')
    if not ios:
        return None
    if not CLIENT.fullmatch(ios) or not CLIENT.fullmatch(web) or ios == web:
        raise ValueError('Distinct real iOS and Web OAuth client IDs required')
    # A plist round trip copies nested containers without altering the source.
    result = plistlib.loads(plistlib.dumps(original))
    reverse = '.'.join(reversed(ios.split('.')))
    types = []
    for item in result.get('CFBundleURLTypes', []):
        if item.get('CFBundleURLName') == 'google-sign-in':
            continue
        schemes = item.get('CFBundleURLSchemes', [])
        kept = [s for s in schemes if not s.startswith('com.googleusercontent.apps.')]
        if kept:
            types.append({**item, 'CFBundleURLSchemes': kept})
    types.append({'CFBundleURLName': 'google-sign-in', 'CFBundleTypeRole': 'Editor',
                  'CFBundleURLSchemes': [reverse]})
    result.update(GIDClientID=ios, GIDServerClientID=web, CFBundleURLTypes=types)
    defines = [base64.b64encode((k+'='+v).encode()).decode() for k, v in
               [('GOOGLE_WEB_CLIENT_ID', web), ('GOOGLE_IOS_CLIENT_ID', ios)]]
    xcconfig = ('// Generated from public OAuth IDs. No secret or signing material.\n'
                'DART_DEFINES = $(inherited),'+','.join(defines)+'\n')
    return result, xcconfig


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
    p.add_argument('--apply', action='store_true')
    args = p.parse_args()
    root = args.root.resolve()
    config = json.loads((root/'config/release.public.json').read_text())
    path = root/'ios/Runner/Info.plist'
    result = prepare(config, plistlib.loads(path.read_bytes()))
    if result is None:
        print('Google iOS client is not configured. No files changed; no client ID invented.')
        return
    if args.apply:
        info, xcconfig = result
        path.write_bytes(plistlib.dumps(info, sort_keys=False))
        (root/'ios/Flutter/OAuth.generated.xcconfig').write_text(xcconfig)
        print('iOS callback and Dart public OAuth configuration prepared. Signing unchanged.')
    else:
        print('Public iOS/Web IDs are syntactically valid. Callback can be prepared with --apply. No files changed.')


if __name__ == '__main__':
    main()
