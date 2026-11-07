"""Package reviewed source and newly built products; excludes private state.
The output must not already exist. No Git history or credentials are bundled.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import zipfile

root=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('output',type=Path);p.add_argument('--report-dir',type=Path,default=Path('docs/final_20261107'));a=p.parse_args()
output=a.output.resolve()
if output.exists():p.error('Output already exists; choose a new file')
files={}
def permitted(path):
    n=path.name.lower()
    return (n not in {'.env','telegram.env','key.properties','local.properties'}
        and not (n.startswith('.env.') and not n.endswith('.example'))
        and path.suffix.lower() not in {'.jks','.keystore','.p8','.p12','.pfx','.pem','.key','.dump','.log','.pyc'}
        and not any(x in path.parts for x in {'.git','.venv','__pycache__','.dart_tool','.pytest_cache'}))
tracked=subprocess.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0')
for f in filter(None,tracked):
    path=root/f
    if path.is_file() and permitted(path):files['source/'+f]=path
for folder,prefix in [(root/a.report_dir,'report'),(root/'docs/release_20261107/cv','cv-samples'),(root/'build/products','products')]:
    if folder.exists():
        for path in folder.rglob('*'):
            if path.is_file() and permitted(path):files[prefix+'/'+path.relative_to(folder).as_posix()]=path
for required in ['products/miniapp/web/index.html','products/android-apk/ustoz-jurnalist-store.apk','products/android-aab/ustoz-jurnalist-store.aab','report/TEST_RESULTS.json']:
    if required not in files:raise SystemExit('Missing current artifact: '+required)
issues=[]
patterns=[rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----',rb'\b\d{6,12}:AA[A-Za-z0-9_-]{30,}',rb'\bnpg_[A-Za-z0-9]{10,}']
for arc,path in files.items():
    if path.suffix.lower() in {'.dart','.py','.md','.txt','.json','.yaml','.yml','.html','.js','.sh'}:
        data=path.read_bytes()
        if any(re.search(pat,data) for pat in patterns):issues.append(arc)
if issues:raise SystemExit('Secret-like content found in filenames: '+', '.join(issues))
manifest={}
output.parent.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(output,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    for arc,path in sorted(files.items()):
        content=path.read_bytes();manifest[arc]=hashlib.sha256(content).hexdigest();z.writestr(arc,content)
    z.writestr('SHA256_MANIFEST.json',json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
with zipfile.ZipFile(output) as z:
    bad=z.testzip()
    if bad:raise SystemExit('CRC failed: '+bad)
    for arc,wanted in manifest.items():
        if hashlib.sha256(z.read(arc)).hexdigest()!=wanted:raise SystemExit('SHA mismatch: '+arc)
digest=hashlib.sha256(output.read_bytes()).hexdigest()
output.with_suffix(output.suffix+'.sha256').write_text(digest+'  '+output.name+'\n')
print(json.dumps({'archive':output.name,'files':len(manifest),'crc_ok':True,'all_sha256_verified':True,'secret_findings':0,'sha256':digest},indent=2))
