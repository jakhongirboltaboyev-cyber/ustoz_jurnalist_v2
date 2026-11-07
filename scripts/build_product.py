"""Build an explicitly labelled product, without deployment or secret copying."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess

root = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser()
p.add_argument('target', choices=['miniapp', 'android-apk', 'android-aab', 'ios'])
p.add_argument('--flutter', default='flutter')
a = p.parse_args()
variant = 'miniapp' if a.target == 'miniapp' else 'store'
args = [a.flutter, 'build']
if a.target == 'miniapp': args += ['web', '--release', '--no-web-resources-cdn']
elif a.target == 'ios': args += ['ios', '--release', '--no-codesign']
else:
    if not os.environ.get('USTOZ_SIGNING_PROPERTIES') or not os.environ.get('USTOZ_APPLICATION_ID'):
        p.error('External USTOZ_SIGNING_PROPERTIES and USTOZ_APPLICATION_ID required; never place keys in artifacts')
    args += ['apk' if a.target == 'android-apk' else 'appbundle', '--release']
args += [f'--dart-define=USTOZ_VARIANT={variant}', '--dart-define-from-file=config/release.public.json']
subprocess.run(args, cwd=root, check=True)
out = root/'build'/'products'/a.target
out.mkdir(parents=True, exist_ok=True)
if a.target == 'miniapp':
    subprocess.run(['python3', 'scripts/prepare_web_release.py', 'build/web'], cwd=root, check=True)
    shutil.copytree(root/'build/web', out/'web', dirs_exist_ok=True)
elif a.target.startswith('android'):
    source = root/('build/app/outputs/flutter-apk/app-release.apk' if a.target.endswith('apk') else 'build/app/outputs/bundle/release/app-release.aab')
    shutil.copyfile(source, out/f'ustoz-jurnalist-store.{source.suffix.lstrip(".")}')
revision = subprocess.check_output(['git','rev-parse','HEAD'],cwd=root,text=True).strip()
(out/'BUILD_VARIANT.json').write_text(json.dumps({'variant':variant,'target':a.target,'source_commit':revision,'real_device_verified':False},indent=2)+'\n')
print('Product ready:', a.target, 'variant:', variant)
