"""Seed the pinned Flutter SDK's Gradle cache in the disposable Docker builder.

No application environment, credentials, or local SDK are read. Only call this
with a build-stage SDK (or an isolated test copy), before invoking Flutter.
"""
import hashlib
import io
import os
from pathlib import Path
import shutil
import sys
import tarfile
import tempfile
import time
from urllib.request import Request, urlopen

ARTIFACT = (
    'flutter_infra_release/gradle-wrapper/'
    'fd5c1f2c013565a3bea56ada6df9d2b8e96d56aa/gradle-wrapper.tgz'
)
SHA256 = '31e9428baf1a2b2f485f1110c5899f852649b33d46a2e9b07f9d17752d50190a'
URL = 'https://storage.googleapis.com/' + ARTIFACT
MAX_BYTES = 2 * 1024 * 1024
REQUIRED = ('gradlew', 'gradlew.bat', 'gradle/wrapper/gradle-wrapper.jar')
ALLOWED = set(REQUIRED) | {
    'gradle', 'gradle/wrapper', 'gradle/wrapper/gradle-wrapper.properties', 'NOTICE',
}


def download():
    """Bounded retry, verified TLS, and raw bytes (no HTTP decompression)."""
    for attempt in range(1, 4):
        try:
            request = Request(URL, headers={'Accept-Encoding': 'identity'})
            with urlopen(request, timeout=60) as response:
                if response.status != 200:
                    raise ValueError('unexpected HTTP status')
                payload = response.read(MAX_BYTES + 1)
            if len(payload) > MAX_BYTES:
                raise ValueError('archive exceeds size limit')
            if hashlib.sha256(payload).hexdigest() != SHA256:
                raise ValueError('Gradle Wrapper SHA-256 mismatch')
            return payload
        except (OSError, ValueError) as error:
            if attempt == 3:
                raise RuntimeError(
                    'Verified Gradle Wrapper download failed after 3 attempts'
                ) from error
            print(f'Gradle Wrapper download/verification retry {attempt}/3', flush=True)
            time.sleep(attempt * 2)
    raise AssertionError('unreachable')


def unpack(payload, destination):
    """Reject unexpected paths/links; extract only the files Flutter needs."""
    if hashlib.sha256(payload).hexdigest() != SHA256:
        raise ValueError('Gradle Wrapper SHA-256 mismatch before extraction')
    with tarfile.open(fileobj=io.BytesIO(payload), mode='r:gz') as archive:
        members = archive.getmembers()
        names = [member.name.rstrip('/') for member in members]
        if len(names) != len(set(names)):
            raise ValueError('duplicate archive member')
        for member, name in zip(members, names):
            if name not in ALLOWED or not (member.isfile() or member.isdir()):
                raise ValueError('unexpected archive member or link')
        for name in REQUIRED:
            member = archive.getmember(name)
            if not member.isfile() or member.size <= 0 or member.size > MAX_BYTES:
                raise ValueError('missing or invalid Gradle Wrapper file')
            target = destination / name
            target.parent.mkdir(parents=True, exist_ok=True)
            with archive.extractfile(member) as source, target.open('wb') as output:
                shutil.copyfileobj(source, output)
            target.chmod(0o755 if name == 'gradlew' else 0o644)


def bootstrap(sdk):
    version = (sdk / 'bin/internal/gradle_wrapper.version').read_text().strip()
    if version != ARTIFACT:
        raise ValueError('Unsupported Flutter Gradle artifact; review pin and checksum')
    payload = download()
    cache = sdk / 'bin/cache'
    cache.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='verified-gradle-', dir=cache) as temporary:
        stage = Path(temporary)
        unpack(payload, stage)
        target = cache / 'artifacts/gradle_wrapper'
        for name in REQUIRED:
            output = target / name
            output.parent.mkdir(parents=True, exist_ok=True)
            os.replace(stage / name, output)
        # Match Flutter's own cache contract; never stamp an unverified download.
        stamp = stage / 'gradle_wrapper.stamp'
        stamp.write_text(version)
        os.replace(stamp, cache / stamp.name)
    print('Gradle Wrapper SHA-256 verified; Flutter build cache ready', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Usage: bootstrap_flutter_gradle.py BUILD_STAGE_FLUTTER_SDK')
    bootstrap(Path(sys.argv[1]))
