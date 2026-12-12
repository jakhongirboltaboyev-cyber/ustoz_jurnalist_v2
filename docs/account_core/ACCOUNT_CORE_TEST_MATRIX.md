# Account Core 1A sinov matritsasi

| ID | Muhit va boshlang‘ich shart | Amal va kutilgan natija | Dalil | Holat |
|---|---|---|---|---|
| BASE-DB | Lokal test SQLite bazalari | Backend baseline to‘plami | Yakuniy lokal backend to‘plami: 203 o‘tdi, PostgreSQL uchun 5 test skip | PASS |
| BASE-FL | Lokal SDK | Baseline statik tahlil | No issues found | PASS |
| AUTH-TX | Bo‘sh SQLite test bazasi | Sessiya insert xatosidan keyin hech bir yangi account yozuvi qolmaydi | test_failed_first_session_leaves_no_partial_account | PASS |
| OWNER-GRANT | Owner va oddiy fixture akkaunti | Owner-only siyosatida boshqa akkauntga grant 403 | test_owner_binding_rejects_other_privileged_role | PASS |
| SESSION-REVOKE | Yaroqli fixture sessiya | Logout ikki marta 204, keyingi profil so‘rovi 401 | test_login_stable_subject_and_logout | PASS |
| SYNC-OLD | Fixture account, revision 2 | Avvalgi mutatsiya revisionni o‘zgartirmaydi | test_delayed_mutation_cannot_replace_newer_revision | PASS |
| RESTART-SQLITE | Izolyatsiyalangan lokal SQLite | FastAPI lifespan qayta ochilganda sessiya, UUID, profil va revision saqlanadi | 2026-12-12 inline TestClient tekshiruvi | PASS |
| PG-E2E | Alohida PostgreSQL | Migration, parallel login, restart, race va rollback | Postgres.app DMG SHA-256 manba qiymatiga mos; app va server binarlarining code signature tekshiruvi muvaffaqiyatsiz, binar ishga tushirilmadi. | BLOCKED |
| DEVICE | Jismoniy Android | Google, restore, logout, update va regressiyalar | Foydalanuvchi jismoniy qurilma yo‘qligini bildirdi; Android Studio emulatori bilan almashtirildi | BLOCKED |
| CROSS | Ikki mustaqil klient | Bir xil UUID va sync | Real klientlar bilan bajarilmagan | NOT RUN |
| BENCH-SQLITE | Lokal TestClient va SQLite, fixture verifier | 30 ta warm login | Min 14.63 ms, median 17.54 ms, p95 23.03 ms, max 24.30 ms | PASS |
| BENCH-DEVICE | Haqiqiy provider va qurilma | Har bir segment, cold start, PostgreSQL o‘lchovi | O‘lchov olinmagan | NOT RUN |
| WEB-LIFECYCLE | Chrome, synthetic API dependency | Duplicate taps, cancelled A after successful B, pending failure, offline logout | `flutter test --platform chrome --dart-define=USTOZ_API_URL=https://account-test.invalid --dart-define=GOOGLE_WEB_CLIENT_ID=account-test test/web`, 6 passed | PASS |
| READY-SESSION | Migratsiya qilingan vaqtinchalik SQLite | Session jadvali mavjudligida readiness, jadval olib tashlansa rad etish | test_readiness_requires_session_storage | PASS |
| FINAL-DB | Lokal test to‘plami | Account, provider, sync, readiness va deletion | 203 passed, 5 PostgreSQL test skipped (`/private/tmp/ustoz-account-backend-followup.log`) | PASS |
| EMU-ADMISSION | Android Studio AVD, offline fixture | Abituriyent esse/qayta ochish va suhbat yo‘li | `admission_device_test.dart`, `/private/tmp/ustoz-emulator-admission-retry.log` | PASS |
| EMU-JOURNEY | Android Studio AVD, offline fixture | Mehmon → tavsiya → progress → Notiqlik → Tahlilchi → O‘girish → Suflyor | `/private/tmp/ustoz-emulator-hostgpu-regressions.log`, `JOURNEY_DEVICE:PASS` | PASS |
| EMU-SUFLYOR | Android Studio AVD, offline fixture | Matn aylanishi, haqiqiy audio yozuvi/ijro/eksport/ulashish | 4 yo‘nalish, ruxsat so‘rovi, haqiqiy 46,783 bayt OGG yozuvi, ijro, Downloads save va share sheet; `/private/tmp/ustoz-emulator-suflyor-device.log` | PASS |
| CHECKPOINT-01 | `7c8ac64` toza checkout | Backend import, Flutter analyze va Web release build | Build chiqdi, deletion assetlari manbaga mos, PR moduli yo‘q | PASS |

## Spetsifikatsiya IDlari

PASS ko‘rsatilgan fixture testlari faqat jadvaldagi muhitda tasdiqlangan. NOT RUN holatida shu ID bo‘yicha to‘liq dalil yo‘q.

| ID | Ssenariy va kutilgan natija | Muhit | Dalil | Status |
|---|---|---|---|---|
| AC-001 | Yangi Google account bilan birinchi login: bitta user, bitta identity, kerakli profil va sync record. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-002 | Xuddi shu Google account bilan qayta login: bir xil UUID. | SQLite / backend | test_login_stable_subject_and_logout | PASS |
| AC-003 | Boshqa Google account: boshqa UUID. | SQLite / backend | test_username_avatar_and_session_ownership | PASS |
| AC-004 | Bir xil Google subject bilan 20 parallel login: duplicate user yo‘q. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| AC-005 | Birinchi login paytida profile insert failure: qisman yaratilgan account yo‘q. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-006 | Identity insert failure: orphan user yo‘q. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-007 | Server commitidan keyin response yo‘qoladi: retry yangi user yaratmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-008 | Google email o‘zgaradi, subject o‘zgarmaydi: bir xil UUID. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-009 | Invalid Google signature: 401 yoki amaldagi xavfsiz rad etish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-010 | Noto‘g‘ri audience. | Backend verifier | test_google_claims_must_match | PASS |
| AC-011 | Noto‘g‘ri issuer. | Backend verifier | test_google_claims_must_match | PASS |
| AC-012 | Muddati tugagan Google token. | Backend verifier | test_google_claims_must_match | PASS |
| AC-013 | Bo‘sh subject. | Backend verifier | test_google_claims_must_match | PASS |
| AC-014 | Noto‘g‘ri token formati. | Backend verifier | test_invalid_and_missing_token | PASS |
| AC-015 | Google client ID sozlanmagan. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AC-016 | Verification provider vaqtinchalik ishlamaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-001 | Oddiy successful login. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-002 | Google account tanlashni bekor qilish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-003 | Google token null. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-004 | Backend auth timeout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-005 | Auth response invalid JSON. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-006 | Auth response required field missing. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-007 | /v1/me timeout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-008 | /v1/me/account timeout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-009 | /v1/me/identities timeout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-010 | Profile user UUID mismatch. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-011 | Repository open failure. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-012 | Secure storage write failure. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-013 | Pending login davomida process kill. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-014 | Storage yozuvi davomida process kill. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-015 | Successful login’dan keyin app restart. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-016 | Expired token bilan app restart. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-017 | Revoked token bilan app restart. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-018 | Blocked account bilan app restart. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-019 | Internet yo‘q holda app restart. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SE-020 | Internet tiklanganda revalidation. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-001 | Google tugmasini 10 marta tez bosish. | Chrome / fixture API | account_login_lifecycle_test.dart | PASS |
| RC-002 | Login davomida orqaga qaytish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-003 | Login davomida logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-004 | A login kechikadi, B login tugaydi, A response keladi. | Chrome / fixture API | account_login_lifecycle_test.dart | PASS |
| RC-005 | A sync response B account ochilgandan keyin keladi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-006 | Eski login dialog disposed bo‘lgandan keyin callback. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-007 | Background → foreground davomida login. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-008 | Bir vaqtning o‘zida ikki resume event. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-009 | Eski accountning 401 response’i yangi account sessiyasiga ta’sir qilmasligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RC-010 | Eski accountning delayed revocation’i yangi sessionni bekor qilmasligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-001 | Joriy session haqiqiy. | SQLite / backend | test_login_stable_subject_and_logout | PASS |
| SL-002 | Session expiration chegarasidan oldingi vaqt. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-003 | Session expiration bilan aynan teng vaqt. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-004 | Session expirationdan keyin. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-005 | Session revoked. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-006 | Unknown token. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-007 | Missing token. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-008 | Malformed Authorization header. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-009 | Blocklangan account session. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-010 | Account unblock bo‘lganda amaldagi session siyosati. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-011 | Deleted accountning eski credentiali. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-012 | Native online logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-013 | Native offline logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-014 | Logout revocation queue retry. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-015 | Web online logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-016 | Web offline logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-017 | Bir necha marta logout. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-018 | Ikki qurilmada mustaqil sessiya. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SL-019 | Boshqa sessiyalarni bekor qilish. | SQLite / backend | test_username_avatar_and_session_ownership | PASS |
| SL-020 | API environment almashtirilgan holat. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-001 | A account profile B accountda ko‘rinmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-002 | A CV B accountda ko‘rinmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-003 | A portfolio B accountda ko‘rinmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-004 | A progress B accountda ko‘rinmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-005 | A esse qoralamasi B accountda ko‘rinmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-006 | A Suflyor matni B accountga o‘tmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-007 | A audio yozuvi B accountga o‘tmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-008 | A avatar B accountda chiqmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-009 | A pending sync B account tokeni bilan yuborilmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-010 | Logout’dan keyin browser back himoyalangan profilni ochmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-011 | Android back eski account sahifasini ochmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-012 | A accountga qayta kirilganda A lokal ma’lumotlari to‘g‘ri tiklanadi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-013 | Mehmon ma’lumotlari account ma’lumotlaridan ajratilgan. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DI-014 | Production va test environment ma’lumotlari ajratilgan. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-001 | Mehmon ma’lumoti yo‘q. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-002 | Mehmon ma’lumoti bor, yangi account. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-003 | Mehmon ma’lumoti bor, mavjud server account. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-004 | Lokal ma’lumotni bog‘lash tanlovi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-005 | Server ma’lumotini tiklash tanlovi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-006 | Tanlovni bekor qilish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-007 | Binding davomida internet uzilishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-008 | Binding davomida process kill. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-009 | Binding takror yuborilishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DB-010 | Boshqa user repository’sini noto‘g‘ri guest ma’lumoti sifatida bog‘lash urinishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-001 | To‘g‘ri base_revision. | SQLite / backend | test_sync_isolation_retry_and_conflict | PASS |
| SY-002 | Eski base_revision. | SQLite / backend | test_sync_isolation_retry_and_conflict | PASS |
| SY-003 | Kelajakdagi noto‘g‘ri revision. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-004 | Bir xil mutation takrorlanishi. | SQLite / backend | test_sync_isolation_retry_and_conflict | PASS |
| SY-005 | Bir xil mutation ID, boshqa payload. | SQLite / backend | test_same_mutation_cannot_change_payload | PASS |
| SY-006 | A, B, kechikkan A mutationlari. | SQLite / backend | test_delayed_mutation_cannot_replace_newer_revision | PASS |
| SY-007 | Ikki qurilma parallel sync. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| SY-008 | Sync transaction o‘rtasidagi DB failure. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-009 | Sync response yo‘qolishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-010 | Eski klientda yangi maydon yuborilmasligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-011 | Null va omitted field farqi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-012 | Boshqa user ID bilan sync urinishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-013 | Sync orqali admin role o‘zgartirish urinishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-014 | Sync orqali account status o‘zgartirish urinishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| SY-015 | Offline queue account almashgandan keyin ajratilgan holda saqlanishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-001 | Google identity lookup. | SQLite / backend | test_identities_and_linking | PASS |
| LI-002 | Telegram identity lookup. | SQLite / backend | test_telegram_sessions_stable_private_and_revocable | PASS |
| LI-003 | Apple identity lookup, konfiguratsiya mavjud bo‘lsa. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-004 | Bir akkauntga ikkinchi provider bog‘lash. | SQLite / backend | test_identities_and_linking | PASS |
| LI-005 | Boshqa accountga bog‘langan provider. | SQLite / backend | test_identities_and_linking | PASS |
| LI-006 | Oxirgi provider unlink. | SQLite / backend | test_cannot_unlink_last_identity | PASS |
| LI-007 | Parallel unlink. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-008 | Bir martalik handoff ikkinchi marta ishlatilishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-009 | Expired handoff. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-010 | Noto‘g‘ri account bilan handoff tasdiqlash. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| LI-011 | Bir xil email bilan avtomatik merge bo‘lmasligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-001 | Owner bo‘lmagan user admin endpoint. | SQLite / backend | test_admin_rbac_and_403_for_regular_user | PASS |
| AD-002 | Forged role. | SQLite / backend | test_owner_binding_rejects_other_privileged_role | PASS |
| AD-003 | Forged owner email. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-004 | Owner Google subject mos emas. | SQLite / backend | test_owner_binding_rejects_other_privileged_role | PASS |
| AD-005 | Owner configuration missing. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-006 | Verified owner Google login. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-007 | Owner bootstrap amaldagi shartlari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-008 | Production owner-only policy. | SQLite / backend | test_owner_binding_rejects_other_privileged_role | PASS |
| AD-009 | Samarasiz role grant muvaffaqiyat sifatida qaytarilmasligi. | SQLite / backend | test_owner_binding_rejects_other_privileged_role | PASS |
| AD-010 | Eski role cache privilege escalation bermasligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-011 | Generic sync orqali RBAC o‘zgarishi rad etilishi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| AD-012 | Admin audit yozuvi init database’da mavjudligi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-001 | Google sozlangan oddiy Web. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-002 | Google sozlangan Telegram Mini App. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-003 | Mini App initData mavjud. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-004 | Mini App initData invalid. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-005 | Oddiy brauzerda initData yo‘q. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-006 | Google GIS script yuklanmaydi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-007 | Web credential mavjudligini storage’da tekshirish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-008 | Web refresh. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-009 | Web logout. | Chrome / fixture API | account_login_lifecycle_test.dart | PASS |
| WB-010 | Browser back. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-011 | Web identity linking handoff. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| WB-012 | Account deletion sahifasi toza build’da mavjud. | Toza Web checkout | Web release build va asset cmp | PASS |
| PG-001 | Blank PostgreSQL migration. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-002 | Mavjud 0004 schema’dan upgrade. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-003 | Mavjud 0005 schema’dan mos upgrade, zarur bo‘lsa. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-004 | Missing admin_audit jadvali. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| PG-005 | Schema revision mismatch. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| PG-006 | Foreign key constraints. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-007 | Unique identity constraints. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-008 | Concurrent first login. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-009 | Concurrent identity unlink. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-010 | Transaction rollback. | Izolyatsiyalangan PostgreSQL | Muhit mavjud emas | BLOCKED |
| PG-011 | Production DB redirect himoyasi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| PG-012 | Clean checkout build. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| PG-013 | Docker image build. | Docker | Muhit mavjud emas | BLOCKED |
| PG-014 | /health. | SQLite / backend | test_http_rejected_and_health_allowed | PASS |
| PG-015 | /ready to‘g‘ri schema bilan. | SQLite / backend | test_readiness_requires_session_storage | PASS |
| PG-016 | /ready noto‘g‘ri schema bilan. | SQLite / backend | test_readiness_requires_session_storage | PASS |
| PG-017 | /ready DB unreachable holatida. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-001 | Disposable account deletion. | SQLite / cloud factory | test_web_deletes_only_google_owner_and_revokes_sessions | PASS |
| DL-002 | Noto‘g‘ri Google credential. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-003 | Session ownership mismatch. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-004 | Noto‘g‘ri origin. | SQLite / cloud factory | test_missing_origin_cookie_confirmation_and_unlinked_account_are_safe | PASS |
| DL-005 | Noto‘g‘ri nonce. | SQLite / cloud factory | test_mismatched_signed_claims_never_delete | PASS |
| DL-006 | Expired challenge. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-007 | Challenge replay. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-008 | Server restartdan keyin challenge. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-009 | Ikki parallel deletion confirmation. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| DL-010 | Deleted account eski session orqali kira olmaydi. | SQLite / cloud factory | test_web_deletes_only_google_owner_and_revokes_sessions | PASS |
| UX-001 | Login tugmasi loading. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-002 | Retry tugmasi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-003 | Google cancellation. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-004 | Internet xatosi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-005 | Server xatosi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-006 | Session expired xabari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-007 | Account blocked xabari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-008 | Identity conflict xabari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-009 | Back button pending holatida. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-010 | Keyboard bilan back. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-011 | AppBar back. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-012 | Browser back. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-013 | Background va foreground. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-014 | Kichik Android ekranida overflow. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-015 | Katta text accessibility sozlamalarida auth UI. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| UX-016 | Dark/light mode, amaldagi dizayn doirasida. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-001 | Suflyor matn rejimi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-002 | Suflyor audio rejimi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-003 | Suflyor offline. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-004 | Tahlilchi. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-005 | O‘girish. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-006 | Kurslar. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-007 | Mavjud Esse darslari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-008 | Mavjud Suhbat darslari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-009 | Media. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-010 | Hamjamiyat. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-011 | Profil. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-012 | CV ochilishi va amaldagi ma’lumotlari. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-013 | Guest shell. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-014 | Mini App shell. | — | Mustaqil dalil qayd etilmagan | NOT RUN |
| RG-015 | PR sahifalari mavjud emas. | Toza Git checkout / Flutter test | PR testlar va manba tekshiruvi | PASS |
| RG-016 | PR backend endpointlari mavjud emas. | Toza Git checkout / Flutter test | PR testlar va manba tekshiruvi | PASS |

## Emulator dalillari

- Android 16 API 36 emulatorda `pr_center_native_device_test.dart` PASS. Ustaxona Tahlilchi, O‘girish va Suflyorni ko‘rsatdi, PR Ustasi ko‘rinmadi.
- `admission_device_test.dart` dastlab FAIL. Lokal repository’ni tekshirish vaqtida `completed=[]` edi. Test faol tugma va yozuv tugashini alohida kuzatgach qayta sinov PASS: dars yakunlandi, esse qayta ochildi, suhbat va fixture izolyatsiyasi tasdiqlandi. Asosiy ilova kodi o‘zgartirilmadi.
- Journey testida asinxron Tahlilchi tugmasini kutish bilan headless Android 16 API 36 emulatorida guest, progress restore, Notiqlik, Tahlilchi, O‘girish va Suflyor navigatsiyasi PASS bo‘ldi; maxfiy matnni lokal saqlash tekshirildi.
- Suflyor aylantirish boshqaruvining to‘rt yo‘nalishi va lokal ekran tasviri o‘tdi. Android tizimining native `RECORD_AUDIO` oynasida “While using the app” tanlandi. Keyingi oqimda 46,783 bayt haqiqiy OGG yozuvi yaratildi, ijro qilindi, SAF orqali Downloads’ga `nutq_suflyor_test.ogg` sifatida saqlandi va share sheet ochildi; hech bir recipient tanlanmay yopildi. Test to‘liq PASS (`/private/tmp/ustoz-emulator-suflyor-device.log`).
- Abituriyent offline fixture’da esse tugashi, saqlanishi, qayta ochilishi, suhbat va akkauntlararo fixture ajratilishini tasdiqladi. Asosiy modul kodinga o‘zgartirish kiritilmadi.
- Android jismoniy qurilma, production imzosi bilan upgrade va haqiqiy Google credential oqimi BLOCKED. Birinchi AVD Google Play Services hisob tanlash sahifasida kutmoqda; Google tasdiqlashi foydalanuvchidan talab etiladi.
- PostgreSQL testlari uchun yuklangan Postgres.app DMG checksum’i e’lon qilingan `e1f45cf63f2dfc4120e9ef3caae7ffe70dade56d54b9f0e00235dce347f847c9` bilan mos tushdi. `codesign --verify --deep --strict` app bundle va `Contents/Versions/17/bin/postgres` uchun `invalid signature` qaytardi. Shuning uchun binar ishga tushirilmadi, test muhitiga ulanmagan holda 5 PostgreSQL testi SKIPPED qoldi.
