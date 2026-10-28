import hashlib
import importlib.util
import io
from pathlib import Path
import tarfile
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location(
    'bootstrap_gradle', Path(__file__).parents[1] / 'bootstrap_flutter_gradle.py'
)
b = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(b)


def fixture(extra=None):
    output = io.BytesIO()
    with tarfile.open(fileobj=output, mode='w:gz') as archive:
        for name in b.REQUIRED:
            data = b'synthetic wrapper fixture'
            member = tarfile.TarInfo(name)
            member.size = len(data)
            archive.addfile(member, io.BytesIO(data))
        if extra is not None:
            archive.addfile(extra)
    return output.getvalue()


class Response(io.BytesIO):
    status = 200


class BootstrapTests(unittest.TestCase):
    def test_http_uses_identity_encoding_and_timeout(self):
        payload = fixture()
        with patch.object(b, 'SHA256', hashlib.sha256(payload).hexdigest()), \
                patch.object(b, 'urlopen', return_value=Response(payload)) as get:
            self.assertEqual(b.download(), payload)
        request = get.call_args.args[0]
        self.assertEqual(request.full_url, b.URL)
        self.assertEqual(request.get_header('Accept-encoding'), 'identity')
        self.assertEqual(get.call_args.kwargs['timeout'], 60)

    def test_corrupt_or_html_downloads_are_retried_and_rejected(self):
        with patch.object(b, 'urlopen', side_effect=lambda *a, **k: Response(b'<html>error</html>')) as get, \
                patch.object(b.time, 'sleep'):
            with self.assertRaisesRegex(RuntimeError, '3 attempts'):
                b.download()
        self.assertEqual(get.call_count, 3)

    def test_transient_network_failure_recovers(self):
        payload = fixture()
        with patch.object(b, 'SHA256', hashlib.sha256(payload).hexdigest()), \
                patch.object(b, 'urlopen', side_effect=[OSError('network'), Response(payload)]), \
                patch.object(b.time, 'sleep'):
            self.assertEqual(b.download(), payload)

    def test_bad_digest_never_extracts(self):
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaisesRegex(ValueError, 'SHA-256'):
                b.unpack(fixture(), Path(d))
            self.assertEqual(list(Path(d).iterdir()), [])

    def test_paths_and_symlinks_are_rejected_even_with_matching_digest(self):
        for name, kind in (('../escape', tarfile.REGTYPE),
                           ('gradlew-link', tarfile.SYMTYPE)):
            member = tarfile.TarInfo(name)
            member.type = kind
            member.linkname = '/etc/passwd' if kind == tarfile.SYMTYPE else ''
            payload = fixture(member)
            with self.subTest(name=name), tempfile.TemporaryDirectory() as d, \
                    patch.object(b, 'SHA256', hashlib.sha256(payload).hexdigest()):
                with self.assertRaises(ValueError):
                    b.unpack(payload, Path(d))
                self.assertEqual(list(Path(d).iterdir()), [])

    def test_verified_files_and_stamp_match_flutter_cache_contract(self):
        payload = fixture()
        with tempfile.TemporaryDirectory() as d:
            sdk = Path(d)
            version = sdk / 'bin/internal/gradle_wrapper.version'
            version.parent.mkdir(parents=True)
            version.write_text(b.ARTIFACT + '\n')
            with patch.object(b, 'download', return_value=payload), \
                    patch.object(b, 'SHA256', hashlib.sha256(payload).hexdigest()):
                b.bootstrap(sdk)
            cache = sdk / 'bin/cache'
            self.assertEqual((cache / 'gradle_wrapper.stamp').read_text(), b.ARTIFACT)
            for name in b.REQUIRED:
                self.assertTrue((cache / 'artifacts/gradle_wrapper' / name).is_file())
            self.assertTrue((cache / 'artifacts/gradle_wrapper/gradlew').stat().st_mode & 0o100)
            self.assertFalse(list(cache.glob('verified-gradle-*')))

    def test_failed_download_does_not_write_stamp(self):
        with tempfile.TemporaryDirectory() as d:
            sdk = Path(d)
            version = sdk / 'bin/internal/gradle_wrapper.version'
            version.parent.mkdir(parents=True)
            version.write_text(b.ARTIFACT)
            with patch.object(b, 'download', side_effect=RuntimeError('failed')):
                with self.assertRaises(RuntimeError):
                    b.bootstrap(sdk)
            self.assertFalse((sdk / 'bin/cache/gradle_wrapper.stamp').exists())

    def test_sdk_version_change_requires_review_before_network(self):
        with tempfile.TemporaryDirectory() as d:
            sdk = Path(d)
            version = sdk / 'bin/internal/gradle_wrapper.version'
            version.parent.mkdir(parents=True)
            version.write_text('different-artifact')
            with patch.object(b, 'download') as get:
                with self.assertRaisesRegex(ValueError, 'Unsupported'):
                    b.bootstrap(sdk)
            get.assert_not_called()


if __name__ == '__main__':
    unittest.main()
