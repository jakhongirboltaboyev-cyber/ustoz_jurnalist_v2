# Account Core 1A arxitekturasi

Flutter OAuth credentialini HTTPS orqali FastAPI’ga uzatadi. Server Google ID tokenini kutubxona orqali tasdiqlaydi. `provider + subject` unikal, ichki UUID shu identity orqali topiladi. Birinchi login identity, profil, sync yozuvi va sessiyani bitta tranzaksiyada saqlaydi. Sessiya tokenining xeshi bazada, tokenning o‘zi native secure storage yoki Web RAM’da turadi.

Qabul qilinayotgan sessiya avval account UUID, active status, identity va repository bilan tekshiriladi. Keyin joriy controller holatiga e’lon qilinadi. Native restore ham server tekshiruvidan o‘tadi. Hozir serverga ulana olmagan sovuq start mehmon holatiga qaytadi. Egaga tegishli offlineUnverified rejimi qolgan ish.

`/v1/sync` foydalanuvchini bearer sessiyadan aniqlaydi. Revision va mutation ID yozuv bloklangan holda tekshiriladi. Snapshot va proyeksiyalar atomik yoziladi. Oxirgi bir xil mutation qayta ishlatilganda shu revision qaytadi. Undan eski asl request o‘z revisioni bilan kelganda 409 qaytadi. Tarixiy ID yangi revision bilan qayta yuborilsa, oxirgi IDdan tashqari server uni avvalgi ID sifatida taniy olmaydi.

Server role filtri tasdiqlangan Google egasi bilan cheklangan. Owner bo‘lmagan foydalanuvchiga admin rol grant qilish 403 qaytaradi. Lokal runner cloud schema readiness tekshiruvini startup’da ishlatadi. Migratsiyani operator test bazasida alohida bajaradi.

Manbalar: [Google Android](https://developers.google.com/identity/sign-in/android/backend-auth), [Google Web](https://developers.google.com/identity/sign-in/web/backend-auth), [Google iOS](https://developers.google.com/identity/sign-in/ios/backend-auth), [Google OIDC](https://developers.google.com/identity/openid-connect/openid-connect), [SQLAlchemy tranzaksiyalari](https://docs.sqlalchemy.org/en/20/orm/session_transaction.html), [Alembic](https://alembic.sqlalchemy.org/en/latest/tutorial.html).

## Account API kontrakti

| Metod va yo‘l | Kirish talabi | So‘rov va muvaffaqiyat | Transaksiya yoki takroriy urinish |
|---|---|---|---|
| POST /v1/auth/google | Google ID token | `id_token` → UUID, session token, expiry | Birinchi identity, profil, sync yozuvi va sessiya atomik. Takror login shu UUID uchun alohida sessiya beradi. |
| POST /v1/auth/telegram | Imzolangan Telegram `init_data` | UUID, session token, expiry | Birinchi account va sessiya bir commit. |
| POST /v1/auth/apple/challenge | Apple sozlamalari | Challenge, state, nonce | Bir martalik, vaqt chegaralangan. |
| POST /v1/auth/apple | Apple credential va challenge | UUID, session token, expiry, Apple subject | Birinchi identity, refresh credential va sessiya bir commit. |
| GET /v1/me | Faol session | UUID, nik, avatar. `roles=true` qo‘shimcha status va rollarni beradi. | Faqat o‘qish. |
| GET /v1/me/account | Faol session | UUID, nik, avatar, status, rollar va yaratilgan vaqt | Faqat o‘qish. |
| GET /v1/me/identities | Faol session | Provayderlar va bog‘langan vaqtlar | Faqat o‘qish. |
| PUT /v1/me/nickname | Faol session | `nickname` → normallashtirilgan nik | Band nik 409. |
| GET /v1/me/nickname/availability | Faol session | `value` → nik va bandlik holati | Faqat o‘qish. |
| GET /v1/me/sessions | Faol session | Sessiya expiry va current belgisi | Token yoki hash berilmaydi. |
| POST /v1/me/sessions/revoke-others | Faol session | 204 | Faqat boshqa sessiyalar o‘chiriladi. |
| POST /v1/auth/logout | Bearer token | 204 | Token xeshi bo‘yicha o‘chiradi. Takror so‘rov 204. |
| POST /v1/auth/link/{google,telegram,apple} | Faol session va provider credential | Linked yoki amaldagi provider javobi | Boshqa akkauntga bog‘langan identity 409. |
| POST /v1/auth/link/requests | Faol session | Provider → handoff request ID | RAM’da muddatli so‘rov. |
| GET /v1/auth/link/requests/{id}/offer | Handoff ID | Provayder va qolgan vaqt | Faqat o‘qish. |
| POST /v1/auth/link/requests/{id}/offer | Handoff ID va provider credential | Provider taklifi | Faqat faol so‘rovga. |
| GET /v1/auth/link/requests/{id} | So‘rov egasining sessiyasi | Provider, status va qolgan vaqt | Faqat o‘qish. |
| POST /v1/auth/link/requests/{id}/approve | So‘rov egasining sessiyasi | Tasdiqlangan bog‘lash | DB identity unikal. Takror tasdiq bir xil holatni qaytaradi. |
| DELETE /v1/auth/link/requests/{id} | So‘rov egasining sessiyasi | Handoff bekor qilinadi | Faqat tegishli so‘rov. |
| DELETE /v1/auth/link/{provider} | Faol session | 204 | Oxirgi provider uzilmaydi. |
| GET /v1/sync | Faol session | Revision va snapshot | Faqat o‘qish. |
| PUT /v1/sync | Faol session | Base revision, mutation ID va snapshot → revision | Revision konflikti 409. Snapshot va proyeksiyalar atomik. |
| DELETE /v1/me | Faol session | 204 | Account va aloqador DB yozuvlari o‘chiriladi. |
| POST /v1/account-deletion/challenge | Same-origin va Google konfiguratsiyasi | Challenge ID, client ID, nonce, HttpOnly cookie | 5 daqiqa, RAM’da. |
| POST /v1/account-deletion/confirm | Same-origin, cookie va imzolangan Google nonce | Tasdiqlangan Google hisobini o‘chiradi, 204 | Bir martalik challenge va account lock. |

401 sessiya yoki provider tasdig‘i yaroqsizligida, 403 bloklangan hisob yoki vakolat yetishmaganda qaytadi. 409 identity, nik yoki sync konflikti. 422 schema validation. 429 challenge limiti. Infratuzilma xatosi login sifatida e’lon qilinmaydi.

## Build takrorlanuvchanligi

Sinov SDK: Flutter 3.47.2, Dart 3.13.2, loyiha lockfile’i. Toza katalogda `flutter pub get --offline`, `flutter analyze --no-pub` va `flutter test --no-pub`. Mini App build `flutter build web --release --no-pub --dart-define=USTOZ_VARIANT=miniapp --no-web-resources-cdn --dart-define-from-file=config/release.public.json` va `python3 scripts/prepare_web_release.py build/web`. Android lokal debug build `flutter build apk --debug --no-pub --dart-define=USTOZ_VARIANT=store`. OAuth emulator build’da `USTOZ_API_URL`, `GOOGLE_WEB_CLIENT_ID` va `USTOZ_VARIANT` berilgan. Release signing materiali ishlatilmagan. Backend testlar vaqtinchalik fixture bazalarida bajariladi, PostgreSQL fixture uchun `DEPLOYMENT_TEST_DATABASE_URL` alohida test bazasiga ko‘rsatishi kerak.

Admin API faqat tegishli server role bilan ochiladi. `GET /v1/admin/users` qidiruv va pagination bilan ro‘yxat beradi. `POST /v1/admin/users/{user_id}/status` statusni tranzaksiyada o‘zgartiradi va audit yozadi. `POST /v1/admin/roles` va `DELETE /v1/admin/roles/{user_id}/{role}` superadmin talab qiladi. `GET /v1/admin/audit` tarixni, `GET /v1/admin/stats` yig‘indilarni qaytaradi. `GET /v1/admin/content`, `GET /v1/admin/content/{content_key}`, `PUT /v1/admin/content/{content_key}` muharrir ish oqimiga xizmat qiladi. Nashr va arxiv uchun admin talab qilinadi. `backend/tests/test_account_admin.py` va `backend/tests/test_account_production_hardening.py` regressiyalarni qamraydi.
