import { readFile } from 'node:fs/promises';
import vm from 'node:vm';
import assert from 'node:assert/strict';
import test from 'node:test';

test('cache cleanup retains unrelated cache/workers and never navigates active drafts', async () => {
  const html = await readFile(new URL('../web/index.html', import.meta.url), 'utf8');
  const script = html.match(/<script>\s*\/\/ Retire[\s\S]*?<\/script>/)[0]
    .replace(/^<script>|<\/script>$/g, '');
  let deleted = [];
  const unregistered = [];
  const caches = { keys: async () => ['flutter-app-cache', 'flutter-temp-cache', 'flutter-app-manifest', 'private-draft-cache'],
    delete: async name => { deleted.push(name); return true; } };
  const registrations = [
    { active: { scriptURL: 'https://app.test/flutter_service_worker.js' }, unregister: async () => unregistered.push('flutter') },
    { active: { scriptURL: 'https://app.test/other-worker.js' }, unregister: async () => unregistered.push('other') },
  ];
  await vm.runInNewContext(script, { navigator: { serviceWorker: { getRegistrations: async () => registrations } }, window: { caches }, caches, URL });
  assert.deepEqual(deleted, ['flutter-app-cache', 'flutter-temp-cache', 'flutter-app-manifest']);
  assert.deepEqual(unregistered, ['flutter']);
  const handlers = {};
  let reloads = 0;
  deleted = [];
  vm.runInNewContext(await readFile(new URL('../web/flutter_service_worker.js', import.meta.url), 'utf8'), {
    self: { addEventListener: (name, fn) => { handlers[name] = fn; }, skipWaiting() {},
      registration: { unregister: async () => {} }, clients: { matchAll: async () => [{ navigate: () => reloads++ }] } }, caches,
  });
  await new Promise((resolve, reject) => handlers.activate({ waitUntil: p => p.then(resolve, reject) }));
  assert.equal(reloads, 0);
  assert.equal(deleted.includes('private-draft-cache'), false);
});
