# Platform recovery audit — 2026-11-04

## Scope and preservation

Starting branch feat/abituriyent-vertical-swipe-20261102 at 0818b43; working tree was clean. Backup branch backup/pre-recovery-20261104_112405 and verified source/history archive: Documents/ustoz_jurnalist_backups/recovery_20261104_112405/before.tar.gz (2398 files, private mode; generated build caches excluded). No reset, clean, force push, old branch deletion, bot switch, local server stop, or production database write occurred.

Working branch fix/platform-recovery-20261104_112405. Transitional worktree /private/tmp/ustoz-schema-bridge, branch fix/recovery-schema-bridge-20261104, based on exactly the current live 0dcaace commit. Both releases are local candidates until the production migration gate is authorized.

## Commit comparison and useful changes retained

0dcaace adds the full AI journalism sample essay and its page/test update. It is retained in full. 0818b43 adds account provider linking, users timestamps/status, RBAC, admin audit/content models, migration 0003, client Account/Admin UI and browser cache changes. These useful capabilities are retained; no wholesale rollback is performed.

0818b43 does not change home.dart, the existing course catalog layout, CV, Notiqlik, Suflyor, spelling/transliteration or bottom navigation. Claims that it changed all original design would be unsupported. Existing blue/red theme, Roboto, logo, butterflies, slogan and vertical feed are preserved. Actual layout repairs apply to wrapping Admin headings on compact screens; scrollable Admin tabs were already present.

## Evidence-backed bugs repaired

- Native/Web role-grant payload used target_user_id although FastAPI requires user_id: 422. Both clients now share AdminContract.
- Search sent search although backend accepts query: filtering silently ignored. Request query is fixed and server total now counts the filtered result.
- Audit UI read target_user_id/created_at/details instead of target_id/occurred_at/metadata. Statistics used synced_snapshots instead of synced_records. These incorrect field names are fixed.
- Audit request cleared the users spinner instead of audit spinner. Fixed.
- Moderation list omits full payload; the editor initialized from that list as {}, risking overwrite. The editor now fetches the existing full content before opening; failed fetch prevents editing.
- Editor could submit draft status over an existing published/archived record and bypass publication control. Server now rejects this for non-admin actors and a regression verifies the original content remains intact.
- Async Admin responses could call setState after leaving the page. Guards are applied; role changes rebuild the authorization view.
- Editor opened the users tab and hit a 403 instead of starting moderation. Editor starts on moderation and does not request admin-only data on initial load.
- Failed account verification retained stale administrator affordances. Roles now fail closed and late results from a prior token/account are ignored.
- Concurrent identity changes could remove the last login provider. Provider operations acquire the canonical owner row lock; link uniqueness conflicts return 409 rather than leaking SQL errors. PostgreSQL locking behavior still requires the PostgreSQL CI lane; SQLite tests do not prove concurrent PG semantics.
- Bootstrap errors echoed arbitrary exception details. They now suppress private connection details.
- Cache code deleted all origin caches/workers and forcibly navigated open clients. Cleanup is now restricted to Flutter cache names/worker. Active editors are not reloaded; localStorage and unrelated caches/workers are retained. Browser VM behavior assertions passed; a persistent Node regression is included in CI.
- Alembic metadata omitted AdminBase. Included for schema comparison; production readiness now checks new account columns too.

## ZIP inventory and content

zip-inventory.json records all relevant source archives and CRC/hash checks. Account/Admin ZIP is an implementation specification, not ready code. Abituriyent contains 10 original photos, 40 unique questions and six track lessons already integrated by c6e6065. Existing IDs and private drafts remain. First-lesson author appendix and legacy 12 lessons remain. Notiqlik, Fake News resources and the old lesson packages are preserved; no duplicate course or fake progress is added.

The full AI essay is already present in 0dcaace; the earlier ZIP only contained an outline. Current full text is kept, not replaced with that older outline. Photo rights and public role assertions remain publication-review items from the source package. The original GPL language ZIP remains available; the previously uncommitted native v1 adapter is not present in this clean Git baseline. Its source was not falsely attributed as a deletion in either compared commit. Existing Web spelling/transliteration services are preserved; no GPL native package was silently added to this cloud release.

## Account/Admin and limitations

Server validates Google proofs and Telegram Mini App HMAC, opaque hashed sessions and status on requests. Role guards remain on all Admin endpoints; hiding a Flutter button is not the authorization mechanism. Linking an already-owned provider returns a conflict, not an automatic merge by email. Last-provider and last-superadmin guards remain. Profile/progress synchronization retains explicit user choice and existing local copies.

Google native linking and server proof endpoints exist. Interactive Google linking in the Web adapter still explicitly throws UnsupportedError; it has not been falsely declared working or tested with a real account. Completing browser Google sign-in also requires a configured authorized origin and personal consent. No real user or superadmin was fabricated. The admin content table is a moderation store, not an automatic replacement for bundled lesson assets. HTTP/fixture tests do not prove live personal sign-in inside Telegram.

## Actual cloud state and migration gate

Render srv-dbgrrr6c6qcc73cg31eg is Free Docker, ohio, branch feat/render-neon-deployment-20261027_162403, Auto Deploy off, /ready health check. Actual Live commit 0dcaace4ba4ed09c4072fc3e25d67d75877d5029. It is NOT 0818b43 or the new recovery release.

Render environment read successfully using the existing authorized CLI credential in memory only: auto migrations false, render-edge-https, Mini App URL matches the public origin, database and Google audience present. No secret values exported or changed.

Neon read-only SQL confirms 0002_webhook and 10 public tables. users/CV/progress/sync counts are zero; telegram_updates has 30 rows in the verified backup snapshot. Direct TLS used sslmode=verify-full plus hostname verification, a trusted CA and channel_binding=require. Consistent pg_dump snapshot restored into a private Unix-socket-only local cluster and exact table counts/revision matched. That temporary validation cluster was stopped; existing local PostgreSQL was untouched. Backup is private and outside Git; see database-readonly-and-restore.json.

Deploying the new account backend now would fail its required 0003 schema check. Migrating first would also break the current live backend's strict 0002 readiness check. The staged solution is: deploy tested old-backend bridge accepting only 0002 or 0003 (all unknown revisions still rejected), run the additive 0003 migration after explicit approval, then deploy the tested recovery release with strict 0003 checks. Auto migration remains off. No downgrade or data deletion is planned. Production migration and this coordinated rollout require separate user confirmation, as requested.

## Validation

Baseline: Flutter analyze clean, 291 Flutter tests, 144 backend tests. Recovery: analyze clean, 295 Flutter tests, 146 backend tests; compact Admin UI, original payload preservation, client/server contract, blocked sessions and editor publication restrictions included. Browser cache behavior test passed in the isolated JavaScript VM. A backend Starlette/httpx deprecation warning is upstream tooling, not a failed test.

Web release builds are generated in /private/tmp/ustoz-recovery-staged-validation/build/web, preserving the existing local server output. Bridge has its own Web build and backend tests. Docker is not claimed locally tested; GitHub's existing CI Docker and PostgreSQL lanes must complete before production rollout. Native Android/iOS and real Google/Telegram personal login were not run for this release. HTTP resource verification is separate: root/ready 200, unauthenticated /v1/me 401, /v1/admin/stats 404 on the old live code; 10 original images and question JSON return 200 with exact local hashes. No new live deploy is claimed before it actually succeeds.

Flutter SDK generates its own legacy worker at build time, including client.navigate. Source worker changes alone are overwritten. A custom bootstrap prevents re-registration; scripts/prepare_web_release.py validates that bootstrap and atomically installs the safe retirement worker after build. Docker runs the same step. This is a build-generator behavior, not a confirmed incremental-cache root cause. Fresh built artifacts are verified after this preparation; existing local server output is not cleaned.
