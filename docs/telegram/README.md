# Ustoz jurnalist — Telegram Mini App

Holat: **@ustozjurnalistbot vaqtinchalik HTTPS manzilga ulandi.** Token getMe orqali tasdiqlandi. Foydalanuvchi Telegram ichida bosh sahifa ochilganini tasdiqladi. Bu barcha funksiyalarning Telegram Android/iOS’da tekshirilganini anglatmaydi.

## Tayyorlangan qismlar

- Mavjud Flutter ilovasining o‘zi webga yig‘iladi; alohida, qisqartirilgan chat nusxasi emas.
- Bosh sahifa, kurslar, Media, Hamjamiyat, profil, CV, Tahlilchi, O‘girish, o‘yin va darslar shu koddan ishlaydi. Avvalgi demo kontent demo bo‘lib qoladi.
- Android/iOS uchun faylli xotira va Google kirishi alohida saqlangan; webda brauzer xotirasi va Telegram kirishi ishlatiladi.
- Telegram BackButton navigatsiya bilan bog‘langan, ilova safe-area insetsni hisobga oladi.
- Kirish: imzolangan `initData` → HTTPS server tekshiruvi → xotiradagi sessiya. Brauzer localStorage ichiga bearer token yoki bot tokeni yozilmaydi.
- HMAC-SHA256, 5 daqiqalik vaqt chegarasi, dublikat parametr/JSON maydonlari va buzilgan imzo rad etiladi. Telegram va Google identifikatorlari avtomatik birlashtirilmaydi.
- Mehmon ma’lumotlari faqat foydalanuvchi tanlovi bilan akkauntga yuboriladi. Sinxronlashdagi to‘qnashuvlar oldingi qoidalar asosida saqlanadi.
- PDF saqlash webda yuklash, mobil qurilmada app hujjat papkasiga yozish orqali bajariladi. Telegram iOS/Android ichida PDF yuklash va ulashish hali qo‘lda sinalishi kerak.
- Bot `/start`, `/app`, `/help` so‘rovlariga ilova tugmasini beradi; menyuga “Ilovani ochish” qo‘yiladi. Faqat shaxsiy chat. Bu buyruqlar haqiqiy botda faollashtirildi; launcher jarayoni ishlayapti.
- Bot sozlamalari almashtirilishidan oldin webhook/menyu/buyruqlar maxfiy lokal zaxiraga yoziladi. Pending updates o‘chirilmaydi. Suhbatlar va foydalanuvchi bazasi o‘chirilmaydi.

## Tokenni xavfsiz kiritish

MacBook’da `scripts/Telegram_tokenini_kiritish.command` faylini Finder orqali ikki marta bosing. Terminal tokenni ko‘rsatmasdan so‘raydi. Yoki loyiha papkasida:

```sh
backend/.venv/bin/python -m backend.setup_telegram
```

Token `backend/telegram.env` fayliga 0600 huquqi bilan saqlanadi; Git’ga kirmaydi. Tokenni chat, Flutter define, web asset, skrinshot yoki Git commitga qo‘ymang. Mavjud haqiqiy token fayli ustiga yozilmaydi.

## Keyingi ulash tartibi

1. BotFather → /mybots → @ustozjurnalistbot → API Token. Yuqoridagi maxfiy terminal oynasiga kiriting.
2. Ommaviy HTTPS manzil kerak. MacBook’ning localhost CA sertifikati Telegram telefonlari uchun yetarli emas. Vaqtinchalik tunnel ochishdan oldin foydalanuvchining alohida ruxsati olinadi; PostgreSQL ommaga ochilmaydi. MacBook uyquga ketsa/o‘chsa, undagi xizmat ishlamaydi. Doimiy foydalanish uchun doimiy hosting kerak.
3. `backend/telegram.env` ichida `TELEGRAM_MINI_APP_URL=https://.../` belgilanadi. TLS sertifikati tekshiruvi o‘chirilmaydi.
4. Backend shu maxfiy konfiguratsiya bilan qayta ishga tushiriladi. `backend/run.py` faqat 127.0.0.1:8443 da HTTPS ishlaydi; hozirgi holatda ommaviy production xizmati emas. Public deploy oldidan rate limiting, monitoring, backup retention va xavfsizlik tekshiruvi talab qilinadi.
5. `backend/.venv/bin/python -m backend.telegram_bot` — getMe orqali aynan kerakli bot ekanini tekshiradi. Token/URL yo‘q bo‘lsa ishlamaydi.
6. `backend/.venv/bin/python -m backend.telegram_bot --configure --replace-webhook` — foydalanuvchi ruxsat bergan bot sozlamalarini zaxiralab almashtiradi. Oldingi boshqa polling jarayoni bo‘lsa, aynan uni aniqlab to‘xtatish kerak; barcha Python jarayonlarini o‘chirmang.
7. `backend/.venv/bin/python -m backend.telegram_bot --run` — launcher ishlaydi; u o‘zi hozir fon xizmatiga o‘rnatilmagan. Ishlaydigan hostingda jarayon nazorati alohida sozlanadi.
8. BotFather’da Main Mini App ham yoqilsa, shu HTTPS URL beriladi. Menyu/inline tugma alohida ham ishlaydi. Tasdiqlanmagan startapp havolasi tayyor deb ko‘rsatilmaydi.
9. Telegram Android va iOS: ochish, kirish, explicit bind/restore, CV PDF, barcha asosiy sahifalar, Fake News to‘liq raund/replay, dars havolasi va qayta ochilganda xotira sinovlari yakunlanadi.

## Lokal qayta yig‘ish

```sh
/Users/macbookpro/flutter/flutter/bin/flutter build web --release --no-web-resources-cdn
/Users/macbookpro/flutter/flutter/bin/flutter analyze
/Users/macbookpro/flutter/flutter/bin/flutter test
/Users/macbookpro/flutter/flutter/bin/flutter test --platform chrome test/web/local_repository_test.dart
/private/tmp/ustoz-account-venv/bin/python -m pytest backend/tests -q
```

Test uchun Python muhiti vaqtinchalik bo‘lsa, `backend/requirements-test.txt` bo‘yicha alohida test muhitini tiklash mumkin. Production bazaga testlar orqali reset qo‘llamang.

## Tekshirilgan natijalar — 2026-10-27

- Flutter analyze: muammo topilmadi.
- Flutter mavjud regressiya sinovlari: 160/160.
- Chrome brauzer xotirasi sinovlari: 3/3.
- Python backend/bot sinovlari: 23/23. TestClient’da httpx deprecation ogohlantirishi bor, testlar o‘tgan.
- Flutter release web build: muvaffaqiyatli, taxminan 51 MB ochilgan fayllar. CanvasKit lokal paketga kiritilgan.
- 390×844 ekranli lokal brauzerda beshta bo‘lim va kirilldan yangi lotinga o‘girish vizual tekshirildi. Haqiqiy suratlar `screenshots/` ichida. Ular Telegram ichidan emas, lokal brauzerdan olingan.
- Browser sinovlari uzilishidan keyin UI boshqaruv vositasida mavjud brauzer qolmadi; keyingi qo‘lda sinovlar bajarildi deb ko‘rsatilmaydi.
- Haqiqiy bot tokeni getMe orqali tasdiqlandi. Telegram foydalanuvchisining akkaunt kirishi/sinxronlash oqimi hali qo‘lda tasdiqlanmagan; HMAC va sessiyalar sintetik testlar bilan tekshirildi.
- Android debug APK yig‘ilishi: muvaffaqiyatli. Emulyatordagi mavjud ilova qayta o‘rnatilmadi.
- Web CV yuklash, Telegram’dagi klaviatura/safe-area/back button, iOS va Telegram’da to‘liq o‘yin raundi hali amalda tasdiqlanmagan.

## Offline cheklovi

Web Mini App’ni birinchi ochish Telegram va internetni talab qiladi. Yuklangan sahifa ichidagi lug‘at, transliteratsiya va o‘yin mexanikasi lokal ishlaydi; sovuq startni yoki brauzer keshini Telegram saqlab qolishini kafolatlamaymiz. Brauzer xotirasi kvotali, origin bo‘yicha ajratilgan va foydalanuvchi/Telegram tomonidan tozalanishi mumkin. URL o‘zgarsa eski localStorage avtomatik boshqa originga ko‘chmaydi; muhim ma’lumotni tekshirilgan akkauntga sinxronlash kerak.

## Zaxira va branch

- Branch: `feat/telegram-mini-app-20261027`
- Ish boshlanishidagi zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/telegram_start_20261027_095807/`
- Asosiy eski loyihalar, mavjud mobil ma’lumotlar va Google sozlamalari o‘chirilmagan.

## Rasmiy manbalar

- Telegram Mini Apps: https://core.telegram.org/bots/webapps
- Telegram Bot API: https://core.telegram.org/bots/api

## VS Code terminali orqali boshqarish

`backend/telegram.env` — maxfiy sozlama. Tokenni `TELEGRAM_BOT_TOKEN=` qatoridagi tenglik belgisidan keyin joylang va Cmd+S bosing. Fayl 0600 huquqi bilan yaratilgan, Git’dan chiqarilgan. Oldingi getpass vositasi mavjud token fayli ustiga yozmaydi; endi token VS Code orqali kiritiladi.

VS Code → Terminal → Run Task → `Ustoz: Telegram server (8444)`: webni yig‘ib, serverni VS Code terminalida ishga tushiradi. Mavjud 8443 mobil server va PostgreSQL saqlanadi. Oddiy terminalda:

```sh
cd /Users/macbookpro/Documents/ustoz_jurnalist_v2
USTOZ_SERVER_PORT=8444 backend/.venv/bin/python -m backend.run
```

Ctrl+C serverni to‘xtatadi. Tokenni kiritganingizdan keyin qiymatini yubormasdan “tokenni joyladim” deb yozing. Serverni lokal ochish hali public HTTPS manzil bermaydi; bu alohida ulanadi. Bot tekshirish/sozlash/ishga tushirish vazifalari ham Terminal → Run Task menyusida bor; ular token va HTTPS URL tayyor bo‘lgach ishlatiladi.

## Token tekshiruvi

2026-10-27: foydalanuvchi VS Code orqali kiritgan token bilan rasmiy getMe tekshiruvi @ustozjurnalistbot ekanini tasdiqladi. Token logga chiqarilmadi. Telegram HTTPS so‘rovlarida certifi CA to‘plami ishlatiladi; sertifikat tekshiruvi yoqilgan. Keyin foydalanuvchi ruxsati bilan vaqtinchalik HTTPS tunnel ochildi, oldingi sozlamalar zaxiralanib, yangi menyu o‘rnatildi.

## Ishlayotgan vaqtinchalik ulanish — 2026-10-27

- Bot: https://t.me/ustozjurnalistbot
- Public URL: https://weekends-strings-magnitude-equality.trycloudflare.com/
- Lokal server: 127.0.0.1:8444, HTTPS.
- Cloudflared: rasmiy 2026.10.4 darwin-amd64 relizi. Arxivning rasmiy SHA-256 summasi tekshirildi; binary app-private katalogda, global tizim papkalari o‘zgarmadi.
- Sertifikat tekshiruvi internet va lokal origin ulanishlarida yoqilgan.
- Public `/health` va `/`: 200. Kirishsiz `/v1/me`: 401. `/backend/telegram.env` va `/.git/config`: 404.
- Telegram’dan qayta o‘qilgan menyu: `web_app`, matni `Ilovani ochish`, URL mos. `/start`, `/app`, `/help` saqlangan. Webhook yo‘q; polling worker ishlaydi.
- Foydalanuvchi Telegram’da bosh sahifa ochilganini tasdiqladi. Haqiqiy Telegram ekranlaridan skrinshot olinmadi; mavjud screenshots faqat avvalgi lokal browser sinovlaridan.

Hozir jarayonlar agent boshqargan terminal sessiyalarida ishlaydi; ular VS Code ichidagi terminalda ochilgan deb hisoblanmaydi. VS Code terminali uchun oltita vazifa tayyorlangan. Ishlayotgan jarayonni takroran ishga tushirmang: server port band bo‘ladi, ikkinchi polling worker Telegram’da to‘qnashishi mumkin.

VS Code’dan qayta boshqarishga o‘tishda avval aynan hozirgi server/tunnel/worker to‘xtatiladi; boshqa Python yoki PostgreSQL jarayonlari o‘chirilmaydi. So‘ng Terminal → Run Task orqali server, tunnel va bot vazifalari ochiladi. Tunnel qayta ochilsa boshqa URL berilishi mumkin: yangi URL’ni maxfiy `telegram.env` ichidagi `TELEGRAM_MINI_APP_URL` ga yozib saqlash, bot menyusini yangilash va worker’ni qayta boshlash kerak. Eski URL’dagi localStorage yangi originga avtomatik o‘tmaydi.

Bu sinov hostingidir. MacBook uyqu/o‘chish, tarmoq uzilishi yoki tunnel to‘xtashi ulanishni uzadi. Avtomatik ishga tushadigan doimiy public xizmat o‘rnatilmadi. Doimiy foydalanish uchun barqaror domen/hosting alohida tanlanadi.
