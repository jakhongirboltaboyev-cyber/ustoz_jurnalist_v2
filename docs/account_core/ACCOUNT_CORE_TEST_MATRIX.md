# Account Core 1A sinov matritsasi

| ID | Muhit va boshlang‘ich shart | Amal va kutilgan natija | Dalil | Holat |
|---|---|---|---|---|
| BASE-DB | Lokal test SQLite bazalari | Backend baseline to‘plami | 199 o‘tdi, PostgreSQL uchun 4 test skip | PASS |
| BASE-FL | Lokal SDK | Baseline statik tahlil | No issues found | PASS |
| AUTH-TX | Bo‘sh SQLite test bazasi | Sessiya insert xatosidan keyin hech bir yangi account yozuvi qolmaydi | test_failed_first_session_leaves_no_partial_account | PASS |
| OWNER-GRANT | Owner va oddiy fixture akkaunti | Owner-only siyosatida boshqa akkauntga grant 403 | test_owner_binding_rejects_other_privileged_role | PASS |
| SESSION-REVOKE | Yaroqli fixture sessiya | Logout ikki marta 204, keyingi profil so‘rovi 401 | test_login_stable_subject_and_logout | PASS |
| SYNC-OLD | Fixture account, revision 2 | Avvalgi mutatsiya revisionni o‘zgartirmaydi | test_delayed_mutation_cannot_replace_newer_revision | PASS |
| RESTART-SQLITE | Izolyatsiyalangan lokal SQLite | FastAPI lifespan qayta ochilganda sessiya, UUID, profil va revision saqlanadi | 2026-12-12 inline TestClient tekshiruvi | PASS |
| PG-E2E | Alohida PostgreSQL | Migration, parallel login, restart, race va rollback | Izolyatsiyalangan server aniqlanmadi | BLOCKED |
| DEVICE | Jismoniy Android | Google, restore, logout, update va regressiyalar | ADB ro‘yxati bo‘sh | BLOCKED |
| CROSS | Ikki mustaqil klient | Bir xil UUID va sync | Real klientlar bilan bajarilmagan | NOT RUN |
| BENCH-SQLITE | Lokal TestClient va SQLite, fixture verifier | 30 ta warm login | Min 14.63 ms, median 17.54 ms, p95 23.03 ms, max 24.30 ms | PASS |
| BENCH-DEVICE | Haqiqiy provider va qurilma | Har bir segment, cold start, PostgreSQL o‘lchovi | O‘lchov olinmagan | NOT RUN |
| WEB-LIFECYCLE | Chrome, synthetic API dependency | Duplicate taps, cancelled A after successful B, pending failure, offline logout | `flutter test --platform chrome --dart-define=USTOZ_API_URL=https://account-test.invalid --dart-define=GOOGLE_WEB_CLIENT_ID=account-test test/web`, 6 passed | PASS |
| READY-SESSION | Migratsiya qilingan vaqtinchalik SQLite | Session jadvali mavjudligida readiness, jadval olib tashlansa rad etish | test_readiness_requires_session_storage | PASS |
| FINAL-DB | Lokal test to‘plami | Account, provider, sync, readiness va deletion | 202 passed, 4 PostgreSQL test skipped | PASS |
| CHECKPOINT-01 | `7c8ac64` toza checkout | Backend import, Flutter analyze va Web release build | Build chiqdi, deletion assetlari manbaga mos, PR moduli yo‘q | PASS |
