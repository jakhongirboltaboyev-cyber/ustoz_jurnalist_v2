# Production account — audit va lokal tuzatish nazorat nuqtasi, 2026-12-08

Bu yakuniy production tayyorligi hisoboti emas. Tashqi tizimlarning real auditi bloklanganligi sabab yangi sxema, maxfiylik va media siyosati productionda o‘zgartirilmadi.

## Haqiqatan bajarilgan lokal tuzatish
backend/app.py: yangi Google foydalanuvchiga emaildan mustaqil 19 belgili random username; mavjud user_id va eski username saqlanadi. Nom 4–24 ASCII harf/raqam/_ ga cheklangan, lower-case, rezerv nomlar rad etiladi; mavjud unique DB constraint va transaction conflict saqlangan. Autentifikatsiyalangan availability endpoint. Eski avatari bor profilga Google picture qayta yozilmaydi. Faqat egasining faol sessiyalari (hash/token chiqarmasdan) ro‘yxati va boshqa sessiyalarni revoke qilish endpointi.
lib/features/accounts/service_native.dart va service_web.dart: revokeOtherSessions metodi. page.dart: tasdiqlash oynali boshqa qurilmalardan chiqish tugmasi va username izohi. GoogleWeb login yaratilgani anglatilmaydi.
backend/tests/test_account_production_hardening.py: account dedup, username, reserved names, boshqa user konflikti, avatar preservation, sessiya isolation/revocation va unauthorized so‘rovlar.

## Natijalar
Lokal backend 211 passed / 4 skipped; Flutter 417 passed; qo‘shimcha account widget 6 passed. Analyze 5 ta avvalgi warning, yangi issue yo‘q. Bu natijalar mocked Google verifierli regressiya, real Google Login PASS emas.

## Komponentlar inventari
- Ichki UUID, provider+subject UNIQUE, kriptografik Google token verify (aud/iss/exp/sub), hashed sessiya: kodda mavjud, LOCAL REGRESSION PASS; production NOT TESTED.
- Native FlutterSecureStorage, user-scoped lokal data, modul sync adapterlari: mavjud; real reinstall/ikkinchi qurilma NOT TESTED.
- Web asosiy login: Telegram-only; talab qilingan Google Web login FAIL/mavjud emas. Web sessiya tokeni faqat xotirada; to‘liq xavfsiz restart persist mexanizmi tayyor emas.
- Profil: server jadvali faqat nickname/avatar; bio, cover, privacy, kasb/ta’lim/hudud, dekor server contractlari mavjud emas. Yangi akkaunt uchun default private API siyosati tayyor emas. Bu joylar maket bilan yashirilmadi.
- Native Google login: mavjud, real test BLOCKED — test qurilma/browser login va ishlaydigan backend/OAuth tasdig‘i kerak; foydalanuvchi tasdiqlashga rozilik bergan, hali sinov bajarilmagan.
- Admin: RBAC, ro‘yxat/qidirish/pagination, bloklash/revocation/audit mavjud. Faqat belgilangan email egasining tasdiqlangan Google sub identifikatoriga bog‘lash hozir yo‘q; bootstrap so‘ralmadi/berilmadi. Username adminlik dalili emas. Real admin login BLOCKED.
- DELETE /v1/me bearer sessiyani yetarli deb biladi: yangi reauth talabi bajarilmagan, kritik FAIL. Alohida web sahifadagi Google nonce challenge mavjud, jonli URL so‘rovi20s timeout, real deletion NOT TESTED. Hech qanday account o‘chirilmadi.
- Kurs/CV/portfolio/user progress: mavjud account snapshot/module_sync yo‘li qayta ishlatiladi. Sertifikat/pullik obuna server entitlementining tayyorligi alohida real audit talab qiladi; to‘lovlar ulangani e’lon qilinmaydi.

## Tashqi bloklar
Render get_selected_workspace va Neon list_projects har qayta urinishda Authentication requested and accepted/retry javobini qaytardi, real state olinmadi. Ulanishni qayta tasdiqlash so‘raldi, foydalanuvchi rozilik berdi, muvaffaqiyat hali tasdiqlanmagan. Real Neon schema, user count/identity, subscription plan NOT TESTED. Production sirlar o‘qilmadi.
Doimiy private media storage yo‘qligi foydalanuvchi tomonidan tasdiqlandi. Avatar/cover upload/crop/EXIF stripping/old-file cleanup ishlaydigan tizim sifatida yaratilmagan. Render ephemeral disk yoki Neon base64 ishlatilmagan.

## Tarif va storage tanlovi
Rasmiy manbalar: https://render.com/docs/free (15min idle,750 free instance hours/workspace); https://neon.com/pricing (Free hozir 1GB DB,100CUh/project,5GB egress; hisobdagi haqiqiy plan tasdiqlanmagan); https://developers.cloudflare.com/r2/pricing/ (Standard10GB-month,1M A/10M B operations free, oshsa pullik). R2 yoki Neon Object Storage private bucket variantlari keyingi tekshiruv uchun; hech biri yoqilmagan. Narxlar kafolat emas. Private obyektlar server authorization bilan stream qilinishi yoki qisqa muddatli signed URL olishi kerak; avatar/cover access siyosatisiz ommaviy URL bo‘lmasin.
App Store Google-only login bo‘yicha 4.8 va account deletion 5.1.1 talablari: https://developer.apple.com/app-store/review/guidelines/ . Ushbu audit App Store mosligini tasdiqlamaydi.

## Eng kichik keyingi xavfsiz reja
1. Render/Neon read-only ulanishini tiklab live schema, revision, real deployment, OAuth audience/origin va existing user IDsni tasdiqlash.
2. Asl Google subni egasining real loginida tasdiqlab, admin bootstrapni alohida tasdiq bilan bog‘lash; boshqa rollar/policy oqibatini tekshirish.
3. Mavjud user_id bilan additiv profil metadata/private-default va case-fold unique index migratsiyasini isolated DBda tekshirish; duplicate eski nomlarni aniqlash. Production migratsiyasidan oldin alohida ruxsat.
4. Google Web login, xavfsiz sessiya persistence/rotation, eski akkaunt ownership va reauth deletion API/UI birgalikda tuzatish.
5. Private storage xizmatini tanlash va credential/ruxsat kelishuvi; keyin crop, optimize, server verify, maxfiylik, orphan cleanup.
6. Ikki real sinov akkaunti bilan hujjatdagi28holatni bajarish. Hozir ularning barchasi NOT TESTED yoki tegishli tashqi blok sabab BLOCKED; mock natija real PASS sifatida ko‘rsatilmaydi.

DB migratsiya yo‘q, production deploy/push yo‘q. Backup: /Users/macbookpro/Documents/ustoz_account_backups_20261208 (Git bundle va CRC tekshirilgan private source ZIP; build/cache/model weights chiqarilgan). Rollback lokal commitni revert yoki alohida checkoutga bundle/ZIPdan tiklash; dirty ishlarni reset --hard bilan yo‘qotmaslik kerak. Avvalgi dirty fayllar saqlangan, test qayta yaratgan CV PDFlar zaxiradan tiklangan.
