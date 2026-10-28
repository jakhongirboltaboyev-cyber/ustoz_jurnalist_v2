# Render Free + Neon deployment tayyorgarligi

Holat: kod tayyorlandi va lokal tekshiruvlardan o‘tdi; bu hujjat haqiqiy deploy yoki webhook o‘rnatilganini anglatmaydi. Ushbu ishda Render/Neon resursi yaratilmaydi, haqiqiy botga setWebhook yuborilmaydi.

## Lokal muhit chegarasi

- `backend/run.py`, `backend/telegram_bot.py`, `backend/telegram_auth.py`, `backend/.env`, `backend/telegram.env` o‘zgartirilmaydi. Nazorat summalari bilan solishtiriladi.
- `backend/app.py` yangi optional factory parametrlariga ega: standart holatda eski bootstrap, HTTPS va static serving saqlanadi. Cloud factory avtomatik DDL’ni o‘chiradi va cheklangan connection pool ishlatadi.
- Local PostgreSQL, 8443/8444 serverlar va polling jarayonlariga stop/restart yuborilmaydi.
- Cloud modullari hech qachon lokal dotenv fayllarini yuklamaydi. Yangi secretlar faqat kelajakdagi hosting Environment/Secrets bo‘limida belgilanadi.
- Ish boshlanishi Git holati toza edi. Xususiy tekshirilgan zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/render_neon_20261027_162403/`.

## Arxitektura

Bitta Render Free Docker web xizmati: tashqi HTTPS → Render proxy → HTTP Uvicorn `0.0.0.0:$PORT` → FastAPI, `/telegram/webhook`, mavjud akkaunt/sync API, Flutter Web. Neon tashqi PostgreSQL ishlatiladi. Alohida background polling worker yo‘q.

`backend/cloud_start.py` — cloud runner. `backend/cloud.py:create_app` — ASGI factory. `backend/run.py` cloud uchun ishga tushirilmaydi.

Render cloud’da `CLOUD_TRANSPORT_MODE=render-edge-https` alohida yoqiladi;
platforma `RENDER=true` markerini ham berishi kerak. Uvicorn `proxy_headers=False`,
`forwarded_allow_ips=''` bilan ishlaydi. `FORWARDED_ALLOW_IPS` talab qilinmaydi va
uning eski qiymati bo‘lsa ham ishlatilmaydi. Cloud transport siyosati Render edge
HTTPS redirect/TLS terminatsiyasi va tarmoq izolyatsiyasiga tayanadi.
Lokal factory standart `direct-https` siyosatini saqlaydi.

`/health` — liveness; `/ready` — migratsiya revisioni va baza jadvallarini tekshiradi. Cloud startup migratsiya/baza yoki `build/web/index.html` yo‘q bo‘lsa xato bilan to‘xtaydi. Health endpointlar ichki HTTP’dan ishlashi mumkin, foydalanuvchi API va webhook esa HTTPS talab qiladi. `TrustedHostMiddleware` public Mini App hostname’ni tekshiradi.

## Webhook xavfsizligi va yetkazish

- Maxsus `X-Telegram-Bot-Api-Secret-Token` sarlavhasi constant-time tekshiriladi. Takrorlangan sarlavhalar rad etiladi.
- So‘rov POST va application/json bo‘lishi, 64 KiB limitdan oshmasligi kerak. Dublikat JSON kalitlari, noto‘g‘ri Unicode/raqam va yaroqsiz update_id rad etiladi.
- Alohida `telegram_updates` jadvali: `(bot_id, update_id)` composite PK, payload digest, bajarilgan vaqt va delivery holati. Xom Telegram xabarlari saqlanmaydi.
- PostgreSQL insert-on-conflict va row lock bir xil yangilanishning parallel qayta yuborilishini serializatsiya qiladi. Muvaffaqiyatsiz vaqtinchalik send butun tranzaksiyani rollback qiladi, webhook 503 qaytaradi. Keyingi urinish yana ishlaydi.
- Telegram 400/403 doimiy rad etish sifatida qayd qilinadi. 401, 429, 5xx va tarmoq uzilishi qayta urinishni talab qiladi. Token va API URL xatolarga/loglarga chiqarilmaydi.
- `/start`, `/app`, `/help` shaxsiy chatda shu ilova tugmasini beradi. Guruh va boshqa botga atalgan buyruqlar e’tiborsiz qoldiriladi. Mini App foydalanuvchi kirishining HMAC tekshiruvi alohida, mavjud tartibda qoladi.
- Javob yuborilgandan keyin, lekin DB commitdan oldin uzilish bo‘lsa, juda kam hollarda takroriy Telegram xabari bo‘lishi mumkin. Tashqi sendMessage uchun mutlaq exactly-once kafolati berilmaydi. Muhim ishlar faqat xotiradagi BackgroundTasks’ga tashlab qo‘yilmaydi.
- Tarixni avtomatik tozalash hozir qo‘shilmagan. Keyinchalik retention va Neon hajmi kuzatiladi.

## Build

Repo ildizi build konteksti bo‘ladi; faqat `backend/` papkasini context sifatida bermang.

Docker Flutter bosqichi rasmiy Git tag `3.47.2`ni va aniq `d3b14c876900e553bc736ca19295fc09e3853e8e` revisionini tekshiradi. `pubspec.lock` majburiy, release web build CDN’siz yig‘iladi. Python bosqichi `requirements-cloud.txt` orqali runtime lock va Alembic’ni o‘rnatadi. Faqat tayyor web va backend non-root foydalanuvchida ishlaydi.

`.dockerignore`: dotenv/telegram.env, signing/kalitlar, dump/arxivlar, Git, venv va SDK/build keshlarini konteyner kontekstiga kiritmaydi. Dev assetdagi ochiq CA `.txt` sertifikati maxfiy kalit emas; private TLS fayllari konteynerga kirmaydi.

Keyingi tekshirish:

```sh
docker build --platform linux/amd64 -t ustoz-render:check .
```

Bu MacBook’da Docker topilmagan; image mahalliy yig‘ilgan deb hisoblanmaydi. `.github/workflows/deployment-checks.yml` backend, PostgreSQL va Docker build tekshiruvlarini belgilaydi; hech qanday deploy, setWebhook yoki cloud resource yaratish amali yo‘q. Workflow hali GitHub’da bajarilmagan.

## Hosting Environment/Secrets

| Kalit | Talab |
|---|---|
| DATABASE_URL | Neon runtime ulanishi; `postgresql+psycopg://`, `sslmode=verify-full`; konteynerda `sslrootcert=/etc/ssl/certs/ca-certificates.crt` |
| TELEGRAM_BOT_TOKEN | Faqat hosting siri; frontend/build argument emas |
| TELEGRAM_WEBHOOK_SECRET | Alohida kriptografik tasodifiy 32–256 belgi: A–Z, a–z, 0–9, `_`, `-` |
| TELEGRAM_MINI_APP_URL | Xizmatning haqiqiy HTTPS root URL’i; query/fragment yo‘q |
| TELEGRAM_BOT_USERNAME | Ixtiyoriy, default `ustozjurnalistbot`; test bot uchun alohida username |
| GOOGLE_WEB_CLIENT_ID | Ixtiyoriy; Google login kerak bo‘lsa belgilanadi |
| CLOUD_TRANSPORT_MODE | Render Free uchun `render-edge-https`; default `direct-https`. Edge rejimida platformaning `RENDER=true` markeri ham talab qilinadi |
| RUN_CLOUD_MIGRATIONS | Standart `0`. Faqat aniq ruxsatli avtomatik migration uchun `1` |
| MIGRATION_DATABASE_URL | Faqat migration amali uchun direct/unpooled Neon ulanishi; TLS verify-full |
| PORT | Hosting beradi; default 10000 |

URL/parollarni terminal tarixiga, argv, Git yoki loglarga qo‘ymang. Cloud CLI’lar environment’dan o‘qiydi; maxfiy ma’lumotni shaxsiy secret manager yoki yashirin terminal prompt orqali faqat shu processga kiriting. Mavjud `.env` va `telegram.env`ni cloud uchun qayta yozmang.

Render Blueprint `autoDeployTrigger: off` va `plan: free` bilan tayyorlangan. Blueprint’ni qo‘llash keyingi alohida amaldir. Cloud secretlar Render’dagi Environment bo‘limiga qo‘lda kiritiladi. Runtime va migration uchun imkon qadar alohida DB role ishlating: runtime faqat schema USAGE, account/webhook jadvallariga DML va alembic_version’ga SELECT oladi; sxema o‘zgartirish huquqi kerak emas.

## PostgreSQL migratsiyasi

`backend/cloud_migrate.py` faqat `MIGRATION_DATABASE_URL`ni o‘qiydi; lokal DATABASE_URL’ga fallback qilmaydi. CLI faqat TLS verify-full bilan Neon hostname’ni qabul qiladi va pooler migration ulanishini rad etadi. PostgreSQL advisory lock bir vaqtning o‘zidagi migratsiyalarni ketma-ket qiladi.

- `0001_accounts`: mavjud sakkizta account jadvalining muzlatilgan sxemasi.
- `0002_webhook`: deduplication jadvali.
- Bo‘sh target: upgrade orqali ikki revision qo‘llanadi.
- Restored target: avval sxema mavjud model bilan to‘liq solishtiriladi. Faqat `--adopt-existing` aniq berilganda baseline stamp va upgrade qilinadi. Noma’lum jadvallar, schema drift yoki yarim tiklangan baza stamp qilinmaydi.
- Natijaviy sxema ham tekshiriladi. Destruktiv downgrade avtomatik bajarilmaydi.

Keyingi operator amallari, maxfiy environment oldindan processga berilgach:

```sh
python -m backend.cloud_migrate
# Faqat tekshirilgan, oldindan tiklangan legacy schema bo‘lsa:
python -m backend.cloud_migrate --adopt-existing
```

MacBook manba bazasidan avval mavjud backup vositasi orqali xususiy dump olinadi. Restore alohida bo‘sh Neon target’ga, direct ulanish va `--no-owner --no-acl` kabi mos huquq sozlamalari bilan bajariladi. Source/target PostgreSQL versiyasi oldindan tekshiriladi: lokal server 18.x, maqsadning mos versiyasi Neon’da amalda tanlanishi kerak. Past versiyaga restore kafolatlanmaydi. Restore hech qachon asosiy lokal bazaga yo‘naltirilmaydi.

Jadval soni va satrlar, UUID/FK/unique cheklovlar, CV JSON, learning/test natijalari va sync revisionlari solishtiriladi. ID’lar qayta yaratilmaydi. Neon Free pool/compute/storage limitlariga mos kichik runtime pool bor: 2 doimiy + 2 overflow ulanish.

Render Free pre-deploy shell/job imkoniyatiga tayanilmaydi. Birinchi migration operator tomonidan alohida bajariladi; xohlansa keyin `RUN_CLOUD_MIGRATIONS=1` va ajratilgan migration siri bilan container start bosqichida ishlatiladi. Legacy adoption start scriptda avtomatik yoqilmaydi.

## Haqiqiy botga o‘tish — hozir bajarilmagan

1. Avval alohida test bot va Neon sinov target’ida sinov. Asosiy lokal bot polling’da qoladi.
2. Docker/CI, public `/ready`, web, auth/sync va Telegram Android/iOS sinovlarini yakunlash.
3. Oxirgi data ko‘chirish uchun qisqa write freeze va yangi dump/restore; backup va taqqoslashni tasdiqlash.
4. Faqat kerakli bot polling jarayonini to‘xtatish. MacBook PostgreSQL va boshqa xizmatlarni to‘xtatmaslik.
5. Operator maxfiy cloud environment bilan quyidagi manual-only vositani ishlatadi. Vosita avval bot identifikatori va public readiness’ni tekshiradi, eski webhook/menu/buyruqlarni 0600 xususiy backupga saqlaydi, pending update’larni saqlagan holda ulaydi:

```sh
python -m backend.telegram_admin --apply-webhook --confirm-bot ustozjurnalistbot --backup-dir /private/tmp/ustoz-webhook-backups
```

6. `getWebhookInfo`, menyu va `/start → ilova → kirish → sync`ni tekshirish. Ulanish kodi hech qachon startup/CI’da o‘zi setWebhook yubormaydi. Eski polling `--configure --replace-webhook` buyrug‘ini cloud’da ishlatmang: u webhook’ni olib tashlaydi.
7. Yangi domen oldingi browser localStorage’ni avtomatik o‘qimaydi; oldindan sinxronlangan yoki eksport qilingan ma’lumotni tiklash tartibi alohida tekshiriladi.

Rollback uchun manual `--remove-webhook` bor; u pending update’larni o‘chirmaydi. Shundan keyingina polling qaytariladi. Neon’da yangi yozuvlar bo‘lsa, eski MacBook snapshotiga ko‘r-ko‘rona qaytilmaydi: cloud yozuvlari saqlanib, moslashtirilgach qaytiladi. Lokal env fayllari avtomatik o‘zgarmaydi.

## Sinovlar va chegaralar

Haqiqiy token va Telegram API o‘rniga barcha webhook/admin testlarida sintetik ma’lumot va stub sender ishlatiladi. PostgreSQL testlari faqat `*_test` bazasidagi tasodifiy alohida sxemalarni yaratadi/tozalaydi; production/reset yo‘q. Existing account testlari odatdagi SQLite sinovida saqlanadi.

Aniq yakuniy natijalar `verification.md`ga yoziladi. Docker engine yo‘qligi, haqiqiy Neon/Render va real webhook sinovi bajarilmagani alohida qayd etiladi. Render Free cold start vaqtida webhook qayta yetkazilishi mumkin; pollingga yashirin fallback yoki xizmatni majburan uyg‘oq tutish qo‘shilmagan. Doimiy production kafolati berilmaydi.

## Rasmiy manbalar

- https://core.telegram.org/bots/api#setwebhook
- https://render.com/docs/free
- https://render.com/docs/blueprint-spec
- https://render.com/docs/web-services
- https://neon.com/docs/import/migrate-from-postgres
- https://alembic.sqlalchemy.org/en/latest/tutorial.html


### Flutter Gradle Wrapper build tuzatishi (2026-10-28)

`flutter pub get` ham universal Gradle Wrapper artefaktini talab qiladi; web build
bo‘lsa ham Flutter uni yuklaydi. `tar -xzf` exit 2 — extraction xatosi, lekin
Render stderr matnisiz uning sababi (buzilgan/truncated yuklama, noto‘g‘ri format,
vosita yoki fayl tizimi xatosi) aniq tasdiqlanmaydi. Debian bookworm-slim’da gzip
odatda bor; faqat “gzip yetishmayapti” degan xulosa isbotlanmagan.

Docker builder endi `gzip`, `tar`, `python3`ni aniq o‘rnatadi va birinchi Flutter
buyrug‘idan oldin `scripts/bootstrap_flutter_gradle.py /opt/flutter` bajaradi.
Skript faqat rasmiy `storage.googleapis.com`dagi SDK versiyasiga mos artefaktni
oladi (55 913 bayt; SHA-256:
`31e9428baf1a2b2f485f1110c5899f852649b33d46a2e9b07f9d17752d50190a`).
TLS tekshiriladi, identity encoding so‘raladi, yuklash va checksum xatosida 3 ta
urinish mavjud. SHA-256 mos kelmaganda extraction va stamp yozish bajarilmaydi.
Kutilmagan yo‘l yoki symlink rad etiladi. Faqat tekshirilgan uchta wrapper fayli
joylangach Flutter’ning `gradle_wrapper.stamp` yoziladi. Flutter kodi o‘zgarmaydi;
bo‘sh stamp bilan yuklashni yashirin o‘tkazib yuborish ishlatilmaydi. SDK versiyasi
almashtirilsa artefakt pin va checksum qayta tekshirilishi kerak.

Bu faqat vaqtinchalik Docker build SDK keshiga tegishli. MacBook SDK’sida skriptni
ishga tushirmang. Backend runtime, Neon, Google OAuth va maxfiy env sozlamalari
bu tuzatish bilan o‘zgarmaydi. `pub get --enforce-lockfile` saqlanadi va endi
alohida build bosqichi bo‘lib logda aniq ko‘rinadi.

Lokal regression: `python3 -m unittest discover -s scripts/tests -v`.
To‘liq Linux tekshiruvi (Docker mavjud muhitda):
`docker build --no-cache --platform linux/amd64 -t ustoz-deployment:gradle-fix .`.
Docker engine yo‘q Mac’da bu tekshiruv bajarildi deb hisoblanmasin. Push va Render
redeploy faqat egasi tasdiqlagach; Render’dagi eski build cache’ni tozalab qayta
build qilish tavsiya etiladi. Haqiqiy build yana to‘xtasa to‘liq `tar` stderr,
HTTP/download va disk xatosi satrlarini saqlang; env/tokenlarni logga chiqarmang.

Lokal tekshiruv natijasi (2026-10-28): bootstrap 8/8; rasmiy arxiv bilan
izolyatsiyalangan SDK cache sinovi o‘tdi; backend 89/89 (bitta mavjud
Starlette/httpx deprecation ogohlantirishi); alohida loyiha nusxasida
`flutter pub get --enforce-lockfile`, `flutter analyze` va
`flutter build web --release --no-web-resources-cdn` muvaffaqiyatli.
Mac Python’ning dastlabki live sinovida lokal CA zanjiri topilmadi; qayta sinovda
mavjud certifi CA fayli faqat jarayonning `SSL_CERT_FILE` o‘zgaruvchisi orqali
berildi, TLS o‘chirilmadi va tizim sozlamalari o‘zgartirilmadi. Debian builder
`ca-certificates`dan foydalanadi. To‘liq Docker/Render rebuild hali bajarilmadi.


### Render Free: forwarded headersiz cloud transport

Render Web Service → Environment’da `CLOUD_TRANSPORT_MODE=render-edge-https`
belgilanadi. Render o‘zi `RENDER=true` beradi. `.env` yoki `telegram.env`ga hech
narsa yozilmaydi. Qo‘lda yaratilgan xizmatga Blueprint qiymatlari avtomatik
qo‘llanmaydi; qiymatni egasi Environment’da saqlab, ruxsatli deploy qiladi.
`FORWARDED_ALLOW_IPS` uchun ingress CIDR izlash yoki taxminiy IP kiritish kerak emas.
Uvicorn forwarded headerlarni hech qachon qabul qilmaydi, eski env qiymati `*`
bo‘lsa ham. Cloud ASGI chegarasi `X-Forwarded-*`, `Forwarded`, `X-Real-IP`ni
ilovaga yetkazmaydi. Raw scope scheme/client o‘zgarmaydi; socket peer foydalanuvchi
IP’si deb ishlatilmaydi. IP asosida autentifikatsiya yoki per-user kvota yo‘q.

Faqat cloud factory Render edge transport siyosatini shared app factory’ga beradi.
Lokal factory environment’da Render flaglari bo‘lsa ham `direct-https` holatida
qoladi: HTTP himoyalangan endpointlar uchun 426 qaytaradi. Edge rejimida backend
HTTP qabul qilishi public HTTP ochildi degani emas: HTTPS va HTTP→HTTPS redirect
Render chegarasida bajariladi. App’da headerga qarab HTTPS redirect qilinmaydi;
shu sabab redirect loop yuz bermaydi. HSTS faqat aniq host uchun, includeSubDomains
va preload’siz qo‘shiladi.

Barcha tashqi origin `TELEGRAM_MINI_APP_URL`dan olinadi: HTTPS DNS host, port 443
yoki standart port, root path, userinfo/query/fragment/wildcard yo‘q. Origin
kanoniklashtiriladi. TrustedHost aniq shu hostni saqlaydi, www redirect yo‘q;
ikki Host sarlavhasi ham rad etiladi. Static slash redirect’lar va kelajakdagi
Location javoblari faqat shu public origin bilan tuziladi; tashqi redirect hozir
qo‘llanmaydi. Google’ning hozirgi ID-token oqimi redirect ishlatmaydi; kelajakda
OAuth authorization-code redirect kerak bo‘lsa, alohida aniq ruxsatli manzillar
siyosati ishlab chiqilishi kerak.

Google OAuth client/audience, imzo/issuer/expiry tekshiruvi, Telegram webhook
secret va dedup, Mini App HMAC, session va DB himoyalari saqlanadi. Origin va
transport siyosati autentifikatsiyaning o‘rnini bosmaydi. CSRF/CORS uchun
forwarded headerlar asos bo‘la olmaydi; mavjud ilova same-origin ishlaydi.
Neon ulanishi va migratsiyalar ushbu o‘zgarishda yangilanmaydi.

**Ishonch chegarasi:** bu rejim faqat Render Free’ning public porti bevosita
internetdan ochilmasligi, HTTP→HTTPS redirect va TLS terminatsiyasi platformada
bajarilishi, Free xizmatga private network kirishi yo‘qligi shartlariga asoslanadi.
`RENDER=true`ning o‘zi kriptografik isbot emas. Rejimni boshqa hostingga ko‘chirish
shu himoyalarni avtomatik bermaydi. Paid/private ingress qo‘shilsa, origin port
bevosita ochilsa yoki har so‘rov TLS’ini mustaqil isbotlash talab qilinsa,
arxitektura qayta ko‘riladi (boshqariladigan mTLS/tunnel va hokazo). Backendning
HTTP scope’i foydalanuvchi ulanishi protokolini mustaqil aniqlay olmaydi.

Manbalar:
- https://render.com/docs/web-services
- https://render.com/docs/free
- https://render.com/docs/outbound-ip-addresses (egress, ingress emas)
- https://uvicorn.dev/settings/

Sinovlar: haqiqiy Uvicorn Config bilan proxy o‘chishi va raw scheme/client
saqlanishi; soxta forwarded headerlar; noto‘g‘ri/duplicate Host; HTTP/HTTPS;
kanonik redirect; Google valid/invalid ID tokenlar (mocked Google verifier
transporti); webhook secret, dedup va Mini App HMAC; lokal HTTP rad etilishi.
Haqiqiy Google/Telegram/Render cloud amallari regressiya testlarida chaqirilmaydi.


Lokal natijalar (2026-10-28): backend **126/126**, bootstrap **8/8**,
alohida loyiha nusxasidagi Flutter **160/160**, `flutter analyze` — xatosiz.
Backendda bitta mavjud Starlette/httpx deprecation ogohlantirishi bor.
`git diff --check` toza. Backend testlari vaqtinchalik SQLite bazalarida ishladi;
Neon yoki lokal production PostgreSQL ishlatilmadi. Google cryptographic library
javoblari testlarda mock qilindi; real Google login/Telegram/Render deploy sinovi
bajarilmadi. Bu Mac’da Docker engine yo‘q, yangi Docker image build bajarilmadi.
Maxfiy env fayllari o‘zgarmadi. Commit va push bajarilmagan.
