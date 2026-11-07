import copy
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location('ios_oauth', Path(__file__).parents[1]/'configure_ios_oauth.py')
oauth = importlib.util.module_from_spec(spec)
spec.loader.exec_module(oauth)


class IOSOAuthTests(unittest.TestCase):
    def setUp(self):
        self.config = {'GOOGLE_IOS_CLIENT_ID': '12345-iosfixture.apps.googleusercontent.com',
                       'GOOGLE_WEB_CLIENT_ID': '12345-webfixture.apps.googleusercontent.com'}
        self.info = {'CFBundleIdentifier': 'uz.ustozjurnalist.app', 'NSMicrophoneUsageDescription': 'Local recording',
                     'CFBundleURLTypes': [{'CFBundleURLName': 'link', 'CFBundleURLSchemes': ['ustozjurnalist']} ]}

    def test_missing_client_does_not_invent_callback_or_mutate(self):
        before = copy.deepcopy(self.info)
        self.assertIsNone(oauth.prepare({'GOOGLE_IOS_CLIENT_ID': ''}, self.info))
        self.assertEqual(before, self.info)

    def test_callback_matches_client_and_preserves_existing_deep_link(self):
        original = copy.deepcopy(self.info)
        info, config = oauth.prepare(self.config, self.info)
        self.assertEqual(info['CFBundleURLTypes'][0]['CFBundleURLSchemes'], ['ustozjurnalist'])
        self.assertEqual(info['CFBundleURLTypes'][1]['CFBundleURLSchemes'], ['com.googleusercontent.apps.12345-iosfixture'])
        self.assertEqual(info['CFBundleIdentifier'], 'uz.ustozjurnalist.app')
        self.assertEqual(self.info, original)
        self.assertNotIn('USTOZ_API_URL', config)
        self.assertNotIn('DEVELOPMENT_TEAM', config)

    def test_repeated_prepare_is_idempotent_and_rotates_only_google_callback(self):
        first, _ = oauth.prepare(self.config, self.info)
        second, _ = oauth.prepare(self.config, first)
        self.assertEqual(first, second)
        new = {**self.config, 'GOOGLE_IOS_CLIENT_ID': '12345-newfixture.apps.googleusercontent.com'}
        changed, _ = oauth.prepare(new, first)
        schemes = [s for entry in changed['CFBundleURLTypes'] for s in entry['CFBundleURLSchemes']]
        self.assertEqual(schemes, ['ustozjurnalist', 'com.googleusercontent.apps.12345-newfixture'])

    def test_rejects_unsafe_invalid_or_identical_clients(self):
        for value in ['$(HOME)', 'https://example.org', '12345-test.apps.googleusercontent.com\nBAD=1', self.config['GOOGLE_WEB_CLIENT_ID'], None]:
            with self.subTest(value=value), self.assertRaises(ValueError):
                oauth.prepare({**self.config, 'GOOGLE_IOS_CLIENT_ID': value}, self.info)


if __name__ == '__main__':
    unittest.main()
