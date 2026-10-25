> Joriy yangilanish: haqiqiy Web va Android OAuth clientlari ulandi. Egasi bajaradigan test-user va Google hisobga kirish bosqichi qoldi. Tafsilot: [oauth_live/STATUS.md](oauth_live/STATUS.md). Quyidagi dastlabki hisobot tarixiy holatni ham saqlaydi.

# Google akkaunt + MacBook server — holat

## Haqiqiy holat

**Butun tizim tayyor deb e’lon qilinmaydi. Google OAuth hali egasi tomonidan yaratilmagan. Haqiqiy Google hisob bilan login va telefondan CV tiklash sinovlari bajarilmadi.**

Tayyorlangan qismlar:
- Rasmiy google_sign_in 7.2.0; serverClientId haqiqiy Web client IDdan olinadi. IDlar yoki Google hisoblari to‘qib chiqarilmadi.
- Profil → Google akkaunt sahifasi: ixtiyoriy kirish, nik, avatar, serverga bog‘langanlik holati, chiqish, server akkauntini o‘chirish va nusxa tanlash. Sozlanmagan holat aniq ko‘rsatiladi.
- Himoyalangan telefon xotirasida server sessiyasi; ID-token lokal JSONga yozilmaydi. Android internet ruxsati bor, cleartext o‘chirilgan; avtomatik OS backupga kriptografik sessiya chiqarilmaydi.
- Mehmonning eski ecosystem-v1.json fayli o‘z joyida. Har bir server UID uchun app-private accounts/<uid> papkasi alohida. Foydalanuvchining aniq roziligisiz mehmon nusxasi serverga yuborilmaydi.
- Revision asosidagi konflikt; server/local nusxa tanlash. Almashtirishdan oldin ikkala nusxa app-private zaxiraga olinadi. Original mehmon nusxasi yozilmaydi.
- Outbox diskka yoziladi, oxirgi snapshotga birlashtiriladi. 30 soniyalik qayta urinish; serverda yangiroq nusxa bo‘lsa avtomatik almashtirish o‘rniga tanlov. Bir xil urinish serverda append qilinmaydi. Server bo‘lmasa lokal xizmatlar ishlaydi.
- Chiqishda sessiya telefondan olib tashlanadi; internet bo‘lmasa server revokatsiyasi himoyalangan navbatda qoladi. Serverga ulanish tiklanganda bekor qilinadi. Bu oflayn paytda server sessiyasi darhol bekor qilindi degani emas.

## MacBook

- Postgres.appning notarizatsiya/code-sign tekshiruvi o‘tdi. PostgreSQL 18.6 o‘rnatildi: /Users/macbookpro/Applications/Postgres.app.
- Faqat 127.0.0.1:54329; ustoz_jurnalist bazasi va alohida ustoz_jurnalist_test bazasi yaratildi. Ilova roli superuser/createdb/createrole emas. Baza fayllari xususiy 0700 katalogda, parollar private 0600 .envda, Gitda emas.
- FastAPI server https://127.0.0.1:8443 da. Self-signed lokal sertifikat `--cacert` bilan tekshirildi; tekshiruv chetlab o‘tilmadi.
- 8 ta jadval yaratildi. Haqiqiy Google foydalanuvchilari hozir **0**.
- /health → 200; sessiyasiz /v1/me → 401; sozlanmagan Google login → 503.
- PostgreSQL va backend uchun foydalanuvchi LaunchAgent xizmatlari o‘rnatildi. MacBook uyg‘oq/ishga tushgan va akkaunt tizimga kirgan paytda xizmatlar ishlaydi. Bu 24/7 hosting kafolati emas.
- PostgreSQL porti internetga ochilmadi; backend ham hozircha lokal loopbackda. Telefonning Wi-Fi tarmog‘idan real ulanish/ishonchli TLS hali tayyor emas.

## Tekshiruvlar

- Backend 15 test: haqiqiy PostgreSQL alohida test bazasida ham, SQLite test muhitida ham o‘tdi. Google tekshiruvchisi faqat testda almashtiriladi. Bu haqiqiy Google login sinovi emas.
- Token yaroqsizligi, Google aud/iss/exp/sub talablari, imzo tekshiruvchi xatosi, sessiya muddati/revokatsiya, bir sub qayta kirishi, nik global takrorlanishi, boshqa akkauntga kira olmaslik, retry va konflikt, akkauntni o‘chirish tekshirildi.
- Dastlabki server dumpi yaratildi, ro‘yxati tekshirildi va alohida test bazasiga tiklanganda 8 jadval tasdiqlandi. Production bazaga restore qilinmadi.
- Flutter test/analyze/build natijalari shu katalog loglarida. Yangi 4 test: HTTPS cheklovi, mehmon nusxasini o‘zgartirmaydigan bardavom navbat, buzilgan snapshotni rad qilish, sozlanmagan loginning soxta muvaffaqiyat bermasligi. Mavjud CV, dars, Fake News, til vositalari va navigatsiya regressiya testlari saqlandi.
- Androidda haqiqiy profil va sozlanmagan akkaunt ekrani ochildi; screenshots katalogida. Real Google login, akkaunt almashtirish va haqiqiy foydalanuvchi CV sini server orqali tiklash tekshirilmadi.
- iOS real qurilma/Xcode sinovi yo‘q; haqiqiy iOS ID bo‘lganda konfiguratsiyani qo‘llaydigan tekshiruvchi skript bor. Apple 4.8 bo‘yicha muqobil login egadan alohida tasdiq talab qiladi; qo‘shilmadi.

## Hali bajariladigan ishlar

1. Egasi Google Cloud OAuth client IDlarini yaratadi: GOOGLE_SETUP.md.
2. Haqiqiy production package/bundle ID va release signing kaliti tanlanadi; release SHA izlari olinadi. Hozir debug izlari tekshirildi.
3. Telefon uchun haqiqiy ishonchli HTTPS nomi/sertifikati, lokal tarmoq bind va ruxsatlari tayyorlanadi. Sertifikat tekshiruvini o‘chirib ishlatish yo‘q.
4. Haqiqiy Google akkaunt bilan birinchi/qayta kirish, akkauntlar almashuvi, CV/test/darsni ikki qurilma o‘rtasida tiklash, konflikt, offline navbat/online qaytish, server o‘chiq holati, chiqish va o‘chirish — qurilmada to‘liq end-to-end sinov.
5. Productiondan oldin rate limit, monitoring, kalit/cert rotatsiyasi, backup retention va privacy policy, schema migratsiyalari/security audit. Hozir internet sinovchilariga server ochilmagan.

## Saqlash

Branch: feat/google-account-sync-20261026. Bosqichlar alohida Git commitlarda.
Zaxira: /Users/macbookpro/Documents/ustoz_jurnalist_backups/accounts_start_20261026/project.tar.gz.
Baza zaxirasi: shu katalogdagi server-initial.dump (private).
Bosh sahifa, logo, kapalak, shior, CV/PDF shablonlari, o‘yin, dars mazmuni va reyting formulalari o‘zgartirilmadi. Faqat profil kirish nuqtasi, startup akkaunt chegarasi va akkaunt sahifasi uchun demo yorlig‘ini o‘chirish parametri qo‘shildi; qolgan sahifalardagi standart dizayn saqlandi.

Yakuniy Flutter tekshiruvi: analyze xatosiz, test 160/160, Android debug APK yig‘ildi. Akkaunt interfeysi yangilangan APK sifatida o‘rnatildi. Eski lokal xotiraning 15 bo‘limi oldingi nusxa bilan tengligi tasdiqlandi (local-data-preservation.json).

Android samolyot rejimida mehmon bosh sahifasi ochildi va skrinshot olindi; tarmoq holati oldingi holatiga qaytarildi. Bu haqiqiy kirilgan akkauntning offline/online end-to-end sinovi emas.

## Asosiy fayllar
- lib/features/accounts/service.dart — HTTPS, himoyalangan sessiya, ajratilgan akkaunt xotirasi va outbox.
- lib/features/accounts/page.dart — Google kirishi, nik, nusxa tanlash va chiqish.
- lib/main.dart — faol lokal akkaunt uchun ilova chegarasi.
- lib/pages/media_profile.dart — profil kirish nuqtasi.
- lib/ui/design.dart — akkaunt ekranida demo yorlig‘ini o‘chirishning ixtiyoriy parametri.
- android/app/src/main/AndroidManifest.xml — HTTPS va backup talablari.
- pubspec.yaml / pubspec.lock — rasmiy Google va secure-storage paketlari.
- backend/app.py, run.py, backup.py, requirements*.txt, tests/test_api.py — server va tekshiruvlar.
- test/account_sync_test.dart — yangi regressiya sinovlari.
- tool/configure_google_ios.py — haqiqiy iOS ID/URL scheme sozlash.
- docs/accounts — audit, yo‘riqnoma, hisobot, tekshiruvlar va skrinshotlar.
