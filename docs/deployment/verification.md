# Deployment tekshiruvi — 2026-10-27

| Tekshiruv | Haqiqiy natija |
|---|---|
| Backend to‘liq pytest | 82 passed |
| Alohida PostgreSQL *_test sxemalaridagi webhook/migration | 55 passed |
| Flutter analyze | No issues found |
| Flutter mavjud testlar | 160 passed |
| Chrome localStorage testlari | 3 passed |
| Flutter Web release build | Passed; /private/tmp/ustoz-render-web-20261027 |
| Render YAML, shell sintaksisi, Python parsing | Passed |
| Himoyalangan 5 lokal fayl checksum | O‘zgarmagan |
| Docker image build | Bajarilmadi — Docker yo‘q |
| GitHub CI | Kod tayyor, hali bajarilmadi |
| Haqiqiy Neon/Render integratsiyasi | Bajarilmadi — resurs yaratilmagan |
| Haqiqiy Telegram webhook | O‘rnatilmadi; API mock/stub bilan sinaldi |

Pytest’da Starlette TestClient/httpx deprecation ogohlantirishi bor; test xatosi emas. PostgreSQL sinovlari ishlab turgan asosiy baza o‘rniga faqat ustoz_jurnalist_test bazasida yangi tasodifiy sxemalarda bajarildi va shu sxemalar tozalandi. DB ulanish qiymatlari yashirildi.

MacBook PostgreSQL (127.0.0.1:54329) va mavjud HTTPS server (127.0.0.1:8444) avvalgi PID bilan tinglayotgani tekshirildi. Ularga restart/stop yuborilmadi. run.py, telegram_bot.py, telegram_auth.py, .env va telegram.env mazmuni checksum orqali o‘zgarmagani tasdiqlandi.

Flutter build ishlayotgan build/web papkasidan tashqariga yozildi. Mobil interfeys yoki app funksiyalariga o‘zgartirish kiritilmadi.

## O‘zgargan va yangi fayllar

- `.dockerignore`
- `.github/workflows/deployment-checks.yml`
- `Dockerfile`
- `alembic.ini`
- `backend/app.py`
- `backend/cloud.py`
- `backend/cloud_config.py`
- `backend/cloud_migrate.py`
- `backend/cloud_start.py`
- `backend/container_health.py`
- `backend/migrations/env.py`
- `backend/migrations/script.py.mako`
- `backend/migrations/versions/0001_accounts.py`
- `backend/migrations/versions/0002_webhook.py`
- `backend/requirements-cloud-test.txt`
- `backend/requirements-cloud.txt`
- `backend/telegram_admin.py`
- `backend/telegram_handlers.py`
- `backend/telegram_webhook.py`
- `backend/tests/conftest.py`
- `backend/tests/test_cloud_migrations.py`
- `backend/tests/test_telegram_admin.py`
- `backend/tests/test_webhook.py`
- `backend/webhook_models.py`
- `docs/deployment/render-neon.md`
- `docs/deployment/verification.json`
- `docs/deployment/verification.md`
- `render.yaml`
- `scripts/render_start.sh`
