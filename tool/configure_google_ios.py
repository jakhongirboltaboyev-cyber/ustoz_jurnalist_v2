"""Apply only owner's real iOS OAuth ID; no generated placeholder identity."""
import os, plistlib, re, shutil
from pathlib import Path
client=os.environ.get('GOOGLE_IOS_CLIENT_ID','')
if not re.fullmatch(r'[A-Za-z0-9-]+\.apps\.googleusercontent\.com',client):
    raise SystemExit('Set the real GOOGLE_IOS_CLIENT_ID in your terminal first. No file changed.')
p=Path(__file__).resolve().parents[1]/'ios/Runner/Info.plist'
backup=p.with_name('Info.before-google.plist')
if not backup.exists():shutil.copyfile(p,backup)
data=plistlib.loads(p.read_bytes())
scheme='com.googleusercontent.apps.'+client.removesuffix('.apps.googleusercontent.com')
entries=data.setdefault('CFBundleURLTypes',[])
if not any(scheme in e.get('CFBundleURLSchemes',[]) for e in entries):
    entries.append({'CFBundleTypeRole':'Editor','CFBundleURLSchemes':[scheme]})
data['GIDClientID']=client
p.write_bytes(plistlib.dumps(data,sort_keys=False))
print('Real iOS client ID and URL scheme configured; original plist retained.')
