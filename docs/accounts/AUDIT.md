# Akkaunt va sinxronlash auditi — 2026-10-26

Boshlang‘ich commit: 05b0161. Branch: feat/google-account-sync-20261026.
Zaxira: /Users/macbookpro/Documents/ustoz_jurnalist_backups/accounts_start_20261026/project.tar.gz (manifest va arxiv ro‘yxati tekshirildi).

- Hozir backend yo‘q; BackendGateway faqat reyting uchun interfeys.
- Lokal fayl: FileRepository ecosystem-v1.json; oldingi nusxa .previous.
- DemoState butun ekotizimni serializatsiya qiladi; yangi autentifikatsiya uni jim almashtirmasligi kerak.
- PostgreSQL/psql, Docker, Homebrew PATH’da topilmadi. Tizimga o‘rnatish uchun egadan ruxsat so‘raldi.
- Android debug applicationId: com.example.ustoz_jurnalist; production ID muhitdan olinadi. Release signing konfiguratsiyasi mavjud bo‘lmasa release to‘xtaydi.
- Google OAuth konfiguratsiyasi hozir tasdiqlanmagan. Soxta ID kiritilmaydi.
- iOS URL scheme hali sozlanmagan. Client ID aniqlanmasdan ishladi deb ko‘rsatilmaydi.
- Server versiyali butun snapshotni saqlaydi; profil/CV/o‘qish/natijalar xususiy proyeksiyalarda. Reyting serverda tasdiqlangan deb belgilanmaydi.
- Konflikt: revision bo‘yicha optimistic concurrency; boshqa nusxa 409, avtomatik birlashtirish yo‘q. Foydalanuvchi tanlovidan oldin mahalliy/server nusxalari saqlanishi kerak.
- Birinchi bog‘lash alohida rozilik talab qiladi; akkaunt almashtirganda boshqa akkaunt ma’lumoti avtomatik yuborilmaydi.

Rasmiy manbalar:
- https://pub.dev/packages/google_sign_in (7.2.0 tekshirildi)
- https://pub.dev/packages/google_sign_in_android
- https://pub.dev/packages/google_sign_in_ios
- https://developers.google.com/identity/sign-in/web/backend-auth
- https://developer.apple.com/app-store/review/guidelines/#login-services

Apple 4.8: Google asosiy akkaunt kirishi bo‘lsa, istisno qo‘llanmagan holatda teng maxfiylikni ta’minlaydigan muqobil login kerak. Sign in with Apple mumkin bo‘lgan yechim; foydalanuvchi roziligisiz qo‘shilmaydi. 5.1.1(v) akkaunt o‘chirishni ham talab qiladi.
