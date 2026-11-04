import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location('web_release', Path(__file__).resolve().parents[1] / 'prepare_web_release.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class PrepareWebReleaseTests(unittest.TestCase):
    def fixture(self, directory, bootstrap='_flutter.loader.load();'):
        d = Path(directory)
        (d / 'index.html').write_text('<html/>')
        (d / 'flutter_bootstrap.js').write_text(bootstrap)
        (d / 'flutter_service_worker.js').write_text('SDK old worker')
        (d / 'source.js').write_text('self.registration.unregister();')
        return d

    def test_replaces_generated_worker_and_preserves_unrelated_files(self):
        with tempfile.TemporaryDirectory() as temporary:
            d = self.fixture(temporary)
            (d / 'main.dart.js').write_text('unchanged application')
            module.prepare(d, d / 'source.js')
            self.assertEqual((d / 'flutter_service_worker.js').read_text(), 'self.registration.unregister();')
            self.assertEqual((d / 'main.dart.js').read_text(), 'unchanged application')

    def test_rejects_bootstrap_registering_legacy_worker(self):
        with tempfile.TemporaryDirectory() as temporary:
            d = self.fixture(temporary, '_flutter.loader.load({serviceWorkerSettings:{}});')
            with self.assertRaises(ValueError): module.prepare(d, d / 'source.js')
            self.assertEqual((d / 'flutter_service_worker.js').read_text(), 'SDK old worker')

    def test_rejects_worker_reloading_active_clients(self):
        with tempfile.TemporaryDirectory() as temporary:
            d = self.fixture(temporary)
            (d / 'source.js').write_text('client.navigate(client.url);')
            with self.assertRaises(ValueError): module.prepare(d, d / 'source.js')
