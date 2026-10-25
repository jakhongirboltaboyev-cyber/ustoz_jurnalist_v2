# Haqiqiy Google OAuth ulanishi — 2026-10-26

Bu fayl avvalgi “OAuth yo‘q” holatidan keyingi joriy yangilanish.

- Google Cloud `ustozjurnalist` loyihasidagi egasi yaratgan Web client tekshirildi va private backend/.envdagi audiencega yozildi; eski sozlama private zaxiraga olindi.
- Egasi aynan shu amalni tasdiqlagach `Ustoz jurnalist Android debug` OAuth client yaratildi. Package va haqiqiy debug SHA-1 bilan cheklangan. Yaratildi oynasi va clientlar ro‘yxati tasdiqlandi; Google tokeni/client secret olinmadi yoki chatga chiqarilmadi.
- Ommaviy client IDlar configuration.json da. Gmail/Drive scopes, AI-agent opsiyasi yoki ommaviy publish yoqilmadi.
- Google Cloud holati: External / Testing; test users 0. Egasi o‘z test emailini kiritishi uchun Add users shakli ochiq qoldirildi. Email o‘ylab topilmadi yoki boshqa sahifalardan yig‘ilmadi.
- Android emulyatorida Accounts: 0. Haqiqiy Google kirishi uchun egasi o‘z hisobini qo‘shishi kerak. Parol va shaxsiy tasdiq agent tomonidan kiritilmaydi.
- Dastlabki lokal leaf sertifikatning Dart tekshiruvi xatosi standart CA + serverAuth sertifikat zanjiri orqali tuzatildi. CA private key va server key xususiy server katalogida, Gitda yo‘q. Faqat CAning ommaviy sertifikati assets/dev/localhost-test-ca.txt da.
- Ushbu CA faqat kDebugMode va localhost/127.0.0.1 endpointda qo‘shimcha trust anchor sifatida ishlatiladi. Hostname, chain va expiry tekshiruvi saqlangan; badCertificateCallback va HTTP ishlatilmaydi. Release faqat odatiy tizim CA ildizlariga tayanadi. Tizimning global trust sozlamasi o‘zgartirilmadi.
- Server cert 90 kun, lokal CA 365 kun; vaqtida yangilash kerak. Yangilangan CA bilan curl: `curl --cacert '.../tls/local-ca.crt' https://127.0.0.1:8443/health`.
- Dart HTTPS probe → 200. Android ilovasida ham “HTTPS serverga ulandi. Google akkauntni tanlang.” holati ko‘rildi: emulyator↔MacBook TLS ishladi. Bu autentifikatsiya muvaffaqiyati degani emas.
- `adb reverse tcp:8443 tcp:8443` orqali faqat emulyatorning loopback ulanishi ishlatiladi. MacBook backend/DB internetga ochilmadi. Bu APK haqiqiy telefon LAN/production ulanishi uchun hali tayyor emas.
- analyze: xatosiz; flutter test: 160/160. Haqiqiy Web ID va https://127.0.0.1:8443 bilan debug APK yig‘ildi va o‘rnatildi.
- APK: /Users/macbookpro/Documents/Codex/2026-10-26/accounts/ustoz-jurnalist-oauth-emulator-debug.apk.

## Egasi yakunlaydigan shaxsiy qadamlar
1. Codex brauzeridagi Add users oynasiga ilovada ishlatadigan Google emailini yozib, Save bosing.
2. Emulyatorda shu Google hisobiga kirishni yakunlang. Parol, 2FA va shaxsiy shartlarni o‘zingiz tasdiqlang; chatga yubormang.
3. So‘ng ilovada Profil → Google bilan kirish orqali shu hisobni tanlang. Lokal nusxani bog‘lash roziligidan oldin ma’lumotlar avtomatik yuborilmaydi.

Haqiqiy Google sub → server sessiyasi → CV/test/dars sinxronlash va boshqa qurilmada tiklash hali yakuniy tasdiqlanmagan. iOS OAuth client, release signing hamda telefon uchun ishonchli LAN/HTTPS alohida qolmoqda.

Google native oynasi ochildi: “Sign in with ease”, telefon/SIM ma’lumotlari bilan hisob qidirish taklifi. Agent hech qanday raqam, SIM ma’lumoti, parol yoki 2FA yubormadi. SKIP bosish urinishi avtomatik ruxsat tekshiruvi tomonidan shaxsiy rozilik bosqichi sifatida rad qilindi; bosish bajarilmadi va qayta urinilmadi. Oyna foydalanuvchi tanlovi uchun ochiq qoldirildi.
