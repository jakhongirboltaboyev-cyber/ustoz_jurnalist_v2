# Mavjud infratuzilmani davom ettirish — 2026-10-31

## 1. Dalillar va hozirgi holat

Lokal baseline: `9992cd33c573e8f9a9bef6bfe24b153426264ed6`.
Tayyorgarlik branch’i: `feat/cloud-handoff-20261031`.
Ish boshida Git toza. Tekshirilgan zaxira:
`/Users/macbookpro/Documents/ustoz_jurnalist_backups/cloud_handoff_20261031/`
(742 tracked fayl, Git history bundle, SHA256; ignored secret fayllar manba arxiviga kiritilmaydi).

| Qism | Tekshirilgan dalil | Xulosa |
|---|---|---|
| Telegram | getMe kerakli botni tasdiqladi; getWebhookInfo URL bo‘sh | Hozir polling, cloud webhook faol emas |
| Mini App | Config trycloudflare origin; /health va yangi kurs assets 200 | Ilova MacBook’dan uzatilmoqda |
| Lokal server | 8443 va 8444 loopback listenerlar | Mobil va Telegram serverlari ishlayapti; to‘xtatilmadi |
| Cloudflare | Mavjud detached tunnel jarayoni | Terminaldan ajratilgan, ammo host MacBookga bog‘liq |
| PostgreSQL | Read-only tranzaksiya, PostgreSQL 18.6, 8 account jadvali, har biri 0 yozuv | Ishlaydi; ushbu tekshiruvda DDL/DML yo‘q |
| GitHub | Avvalgi app-private GH_CONFIG_DIR orqali authenticated read; Private repo tasdiqlandi | Repo mavjud, yangi auth yaratilmadi |
| Remote branch | `feat/render-neon-deployment-20261027_162403` → `d74a8f0` | Yangi lokal yadro/Notiqlik/Esse kursi remote’da hali yo‘q |
| GitHub Actions | 2026-10-28 d74a8f0, c019431, 5257815 runlari success | Eski deploy kodining CI’si o‘tgan |
| GitHub deployments/status | Deployment ro‘yxati bo‘sh, Render status URL yo‘q | Bu Render xizmatining mavjud emasligini isbotlamaydi |
| Render | https://ustoz-jurnalist-v2.onrender.com foydalanuvchi tomonidan berildi; DNS/TCP/TLS tasdiqlandi; /health, /ready va root 25s timeout | Public HTTP readiness tasdiqlanmadi; Dashboard deploy/env loglari hali kerak |
| Neon | Avval foydalanuvchi yaratganini bildirgan; lokal .env hali lokal DBni ishlatadi; joriy Neon hisobot/credential bu processda yo‘q | Neon tayyorligi taxmin qilinmadi; unga ulanish/yozish bajarilmadi |

Lokal jadvallar: users, auth_identities, cv_data, learning_progress, profiles,
sync_records, test_results, user_sessions. Bo‘sh server bazasi guest ma’lumotlari
yo‘q degani emas. Hech bir foydalanuvchi matni yoki profil yozuvi ko‘chirilgani yo‘q.
Bot pending_update_count tekshiruv vaqtida 14 edi; yangi getUpdates chaqirilmadi,
navbat tortib olinmadi yoki tozalanmadi. Bu sonning o‘zi barcha buyruqlar
ishlayapti yoki yo‘qolgan degan xulosa berishga yetmaydi.

## 2. Oldingi mehnat — qayta ishlatiladi

- `backend/telegram_bot.py`: lokal long polling va avvalgi bot menyu boshqaruvi.
- `backend/telegram_auth.py`: Telegram Mini App HMAC/vaqt tekshiruvi.
- `backend/telegram_handlers.py`: /start, /app, /help cloud handleri.
- `backend/telegram_webhook.py`: secret header, body limit, PostgreSQL update dedup,
  rollback/retry va payload digest. Exactly-once tashqi javob kafolatlanmaydi.
- `backend/cloud.py`, `cloud_start.py`, `cloud_transport.py`: qat’iy HTTPS origin,
  TrustedHost, Render edge rejimi, proxy_headers=False; forwarded headerga ishonilmaydi.
- `backend/cloud_config.py`: psycopg + Neon + sslmode=verify-full; maxfiy repr yo‘q.
- `backend/cloud_migrate.py` va Alembic: explicit direct target, schema adoption,
  account ma’lumotlarini saqlash, webhook jadvali; startup avtomatik DDL qilmaydi.
- Dockerfile: pin qilingan Flutter SDK/commit, Gradle artifact tekshiruvi,
  Flutter Web + non-root Python runtime. `c019431` Gradle tar tuzatishi saqlanadi.
- `d74a8f0`: xavfsiz Render edge transport tuzatishi saqlanadi.
- `render.yaml`: bitta Free Docker service, manual deploy, /ready health.
- `.github/workflows/deployment-checks.yml`: backend, alohida PostgreSQL 18 va Docker CI;
  deploy/setWebhook bajarmaydi.

Hozirgi vazifada shu kodlar qayta yozilmadi, yangi platforma yoki worker arxitekturasi yaratilmagan.

## 3. Nega uzilish qaytalanmoqda

Joriy zanjir: Telegram → vaqtinchalik Quick Tunnel → MacBook 8444 → lokal PostgreSQL.
Bot yangilanishlarni MacBook’dan long polling bilan oladi.

Oldingi nosozliklarda bot/server jarayonlari tirik turganida trycloudflare hostname
DNS orqali topilmagan; yangi tunnel va yangi bot URL kerak bo‘lgan. Shu sababni
terminalning yopilishi bilan tenglashtirish noto‘g‘ri. Detached jarayon oynadan
mustaqil, lekin MacBook o‘chishi, uyqusi va uning internetidan mustaqil emas.
Quick Tunnel testing uchun, uptime kafolati yo‘q va qayta yaratilganda hostname o‘zgaradi.
Hozir ishlayotgan tunnelni ushbu auditda almashtirish yoki restart qilish bajarilmadi.

Manba: https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/

## 4. Eng kam o‘zgarishli yechim

Mavjud Render Free + Neon yo‘lini davom ettirish:
Telegram HTTPS webhook → mavjud Render Docker web service → Neon PostgreSQL;
shu xizmat statik Flutter Web’ni ham uzatadi. MacBook, lokal polling va Quick Tunnel
cloud yo‘lining zarur qismi bo‘lmaydi. Alohida doimiy background poller kerak emas.
Named Cloudflare tunnelning o‘zi host MacBook bo‘lsa bu maqsadni hal qilmaydi.

Bu «100% doim uyg‘oq» yoki SLA kafolati emas. Render Free 15 daqiqa inbound
faolliksiz uxlaydi, keyingi request uni uyg‘otadi (odatda taxminan bir daqiqa).
Filesystem ephemeral: persistent foydalanuvchi DB yozuvlari Neon’da saqlanishi shart.
Free soat/bandwidth/traffic limitlari xizmatni to‘xtatishi mumkin; sun’iy keep-alive
pinger yoki pullik xizmat avtomatik yoqilmaydi. Neon Free ham limit/scale-to-zero’ga ega.
Telegram muvaffaqiyatsiz webhookni qayta yuboradi, ammo cheksiz emas; update’lar
24 soatdan ortiq saqlanmaydi. Cold-startdan keyin haqiqiy Telegram testi zarur.

Manbalar:
- https://render.com/docs/free
- https://render.com/docs/web-services
- https://neon.com/docs/introduction/plans
- https://core.telegram.org/bots/api#setwebhook

## 5. Xavfsiz tayyorlangan o‘zgarish

Yangi `backend/deployment_preflight.py` — explicit cloud environment uchun
**offline/read-only** gate. Lokal dotenv yuklamaydi; DB ulanish, migrations,
Telegram API, shell yoki process boshqaruvini chaqirmaydi. JSON hisobot faqat
fixed kodlar; token, parol, private URL yoki exception qiymatlari chiqarilmaydi.

Tekshiradi: mavjud CloudSettings, Render edge opt-in, port/proxy siyosati,
vaqtinchalik origin rad etilishi, RENDER_EXTERNAL_URL bilan origin mosligi,
verify-full uchun readable CA fayli, migration direct/runtime target mosligi,
Flutter index/main build mavjudligi va avtomatik migration ogohlantirishi.
`configuration_valid` faqat format/konfiguratsiya; DB credentials/schema yoki
haqiqiy cloud ishlashi tasdiqlandi degani emas.

Kelajakdagi private cloud environment oldindan processga berilgach:

```sh
python -m backend.deployment_preflight
```

Uni ishlayotgan lokal .env/telegram.env’ni cloud uchun almashtirib ishga tushirmang.
Empty environment bilan ishlatilganda expected blocked natija beradi; bu hozirgi
live Telegram server nosozligi degani emas. Helper startupga ulanmagan,
render.yaml/Dockerfile/run.py yoki cloud entrypoint ishlash tartibi o‘zgarmadi.
Yangi test: backend/tests/test_deployment_preflight.py.

## 6. Cutoverdan OLDINGI majburiy tekshiruvlar

1. Mavjud Render HTTPS manzili aniqlandi: https://ustoz-jurnalist-v2.onrender.com .
   Uning service/repo/branch, Free plan,
   region, Auto Deploy va so‘nggi eventlari faqat read-only tekshirilsin. Yangi
   xizmat yaratilmaydi, mavjud sozlamalar ko‘r-ko‘rona almashtirilmaydi.
2. Render’dagi oxirgi foydalanuvchi xabari DATABASE_URL validatsiyasi edi.
   Endi tuzatilgan deb taxmin qilinmaydi: driver `postgresql+psycopg`, Neon host,
   sslmode=verify-full va konteyner CA `/etc/ssl/certs/ca-certificates.crt` aniq
   tekshirilsin. Parol URL-encoded bo‘lsin; qiymat chat/Git/logga kirmasin.
3. Neon’ning mavjud project/branch/database versiyasi, Direct endpoint va jadvallar
   readonly tekshirilsin. Lokal source major 18. Neon target ko‘rsatkichlari hozir
   noma’lum; past major versiyaga restore avtomatik qilinmaydi.
4. Yangi cloud snapshot olishdan oldin joriy lokal DB backup’i va hisoblari qayta
   tekshirilsin. Eski 0 satr hisobiga tayanib keyingi yozuvlar e’tiborsiz qoldirilmasin.
5. **Guest ma’lumotlari alohida gate:** CV, Notiqlik, Journey va Esse qoralamalari
   origin-specific browser/device xotirasida. PostgreSQL dump ularni olib o‘tmaydi.
   Yangi onrender origin eski Quick Tunnel localStorage’sini o‘qiy olmaydi.
   Zarur foydalanuvchi backup/export va tasdiqlangan restore/re-login rejasi
   sinab ko‘rilmaguncha «barcha ma’lumot ko‘chdi» deb e’lon qilinmaydi. Account va
   guest avtomatik birlashtirilmaydi; yangi core yoki Account qayta yozilmaydi.
6. Google ID-token API audience saqlansin; web client config va yangi origin uchun
   Google Console ruxsati alohida tekshirilsin. Backend env mavjudligi Dart build
   define’lari ham bor degani emas. Telegram login Google konfiguratsiyasini
   o‘z-o‘zidan tuzatmaydi. Bu vazifada OAuth sozlamalari o‘zgartirilmadi.
7. Oldin chatga yuborilgan Neon credential hali amal qilsa, productiondan oldin
   owner uni rotate qilishi kerak; bu audit hech qanday parolni ishlatmadi/almashtirmadi.

## 7. Faqat ALOHIDA TASDIQDAN KEYINGI amallar

A. Yangi branch’ni GitHub’ga push qilish; yangi commitda CI/Docker/PostgreSQL runini
tekshirish. Oldingi Oct28 success yangi Flutter modullari bilan yangi Docker image
ham tekshirildi degani emas. Force push yo‘q. Mavjud deploy branch’i/UI auto-deploy
holati tasdiqlanmaguncha unga merge/push qilinmaydi.

B. Mavjud Neon targetni private readonly tekshirish. Zarur bo‘lsa faqat alohida
ruxsat bilan backup/restore/adopt/migrate; ma’lumotli targetni --clean qilmaslik.
Runtime va migration role’lari imkon qadar ajratiladi. RUN_CLOUD_MIGRATIONS=0 qoladi;
migration CLI operator tomonidan explicit target bilan ishlatiladi.

C. Mavjud Render Free xizmatida tasdiqlangan release branch/commitdan manual deploy,
private Environment qiymatlarini sozlash. Public origin vaqtinchalik URL emas,
shu xizmatning qat’iy HTTPS root manzili bo‘ladi. Oldindan cloud webhook route bor,
ammo haqiqiy botga setWebhook hali yuborilmaydi. Soxta POST secret bilan 403,
/ready 200, public web/course/assets 200, unauth /v1/me 401, secret paths 404,
TrustedHost, forwarded header, login/sync va TLS tekshirilsin.

D. Guest backup gate va readiness o‘tgach, kelishilgan qisqa bot handoff oynasi:
faqat shu botning lokal poller’ini to‘xtatish → private bot settings backup →
`backend.telegram_admin` bilan explicit confirm-bot va secret headerli setWebhook.
Pending updates tashlanmaydi. Yangi menyu/commands qayta o‘qib tasdiqlanadi;
Telegram /start/app/help va yangi kurs telefonda ochilib tekshiriladi.
Webhook faol paytda lokal getUpdates ishga tushirilmaydi.

E. MacBook o‘chiq holatga o‘tish testi faqat ruxsatli oynada: mustaqil telefondan
web/bot ishlashi, idle/cold-start, reconnect, duplicate update va DB persistence.
Live konfiguratsiya o‘zgarmasdan bu mezon bajarildi deb aytilmaydi.

## 8. Rollback

Tasdiqlangan rollback ham alohida boshqariladi: cloud webhookni remove qilish
(drop_pending_updates=False) → webhook bo‘shligi tasdiqi → eski ishlaydigan origin
va menu/commandsni backupdan tiklash → bitta lokal polling worker. Eski vaqtinchalik
origin DNS’da mavjud bo‘lmasa, backup URL’ni ko‘r-ko‘rona qaytarmaslik.

Cloud DBga yozuvlar boshlanganidan keyin eski lokal DBga shunchaki qaytish
ikki xil tarix hosil qiladi. Account write freeze, yangi backup va data reconciliation
zarur. Bu scriptlar hech qachon avtomatik downgrade yoki ikki tomonga blind merge qilmaydi.

## 9. Lokal sinovlar

Yangi alohida temp venv ishlatildi; ishlab turgan backend .venv o‘zgartirilmadi.
Backend: **139 passed**, bitta mavjud Starlette/httpx deprecation warning.
Shundan 13 tasi yangi preflight testlari. SDK bootstrap: **8/8**.
Backend regressiyalari SQLite fixturelarda; production PostgreSQL/Neon’da test DML yo‘q.
Lokal PostgreSQL alohida faqat READ ONLY tranzaksiyada tekshirildi va rollback qilindi.

Haqiqiy joriy cloud deploy, Neon restore, bot switch, yangi Docker image build va
MacBook-off end-to-end testi bajarilmadi. Docker engine bu Mac’da topilmadi.
Flutter/core/frontend o‘zgarmagani uchun bu vazifada oldingi 277 Flutter testini
qayta ishga tushirish talab qilinmadi; ularning avvalgi natijasi yangi cloud E2E testi emas.

Ishlayotgan serverlar/polling/tunnel to‘xtatilmadi yoki restart qilinmadi.
GitHub/Render/Neon’da yozish, setWebhook, .env/telegram.env o‘zgartirish yo‘q.

## Render public manzili bo‘yicha qo‘shimcha dalil

Foydalanuvchi aynan mavjud `https://ustoz-jurnalist-v2.onrender.com` manzilini berdi.
DNS yechildi, TCP ulanish va TLS hostname/certificate tekshiruvi muvaffaqiyatli.
Ammo /health, /ready, / va secret-path probe har biri 25 soniyalik HTTP tekshiruvda
timeout berdi. Bu «xizmat sog‘lom» yoki «aynan DATABASE_URL xatosi davom etmoqda»
deyish uchun yetarli emas. Tarmoq/TLS chegarasi va app readiness alohida ajratildi;
Render Dashboard’dagi joriy deploy status/startup loglarini o‘qish keyingi gate.
Qo‘shimcha web vositasi ham sahifalarni ocha olmadi. Ishlayotgan lokal xizmatni
shu tasdiqlanmagan cloud manzilga o‘tkazish bajarilmadi. Bounded natijalar:
`render-readonly-20261031.json`.
