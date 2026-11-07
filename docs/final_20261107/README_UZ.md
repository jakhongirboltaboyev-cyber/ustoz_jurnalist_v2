# Ustoz jurnalist — mustaqil reliz tekshiruvi

**Holat: barcha platformalar uchun yakuniy reliz EMAS.** Ba'zi muhim talablar haqiqiy qurilma, imzolash ma'lumotlari yoki modularo sinxronlash talab qiladi va bajarilmagan. Ushbu paketga muvaffaqiyatsiz yoki eski Android reliz artefaktlari kiritilmagan.

## Tekshirilgan manba

- Berilgan nomzod ZIP: `Ustoz_jurnalist_20261107_candidate.zip`
- Nomzod ZIP SHA-256: `f4e62e972e32e2b3caadd54b78ba8d272c9363ce3dabbdd6f1342b22b68a21de`
- 1,451 arxiv yozuvining CRC/manifest tekshiruvi mos keldi.
- Nomzod Git branch: `feat/final-product-variants-20261107`; hisobot commit `cf47ac3`; kod commit `02d44c1`.
- Mustaqil patch branch: `fix/final-product-review-20261107`.
- Tuzatilgan kod commit: `f521231d51fb674c7891bc4f5c5047f2a3f3985d`.
- Asosiy loyiha `/Users/macbookpro/Documents/ustoz_jurnalist_v2`, branch `feat/maqola-eight-lessons-20261106`, HEAD `291c528` va uning saqlanmagan ishlari o'zgartirilmadi.

## Tuzatilgan muammolar

- Native sessiya muddati tugashi yoki server `403` qaytarishida faol token va ro'l holati bekor qilinadi; eski sessiyani Secure Storage'dan o'chirish xatosi foydalanuvchiga bildiriladi, lokal qoralamalar saqlanadi.
- Web/Mini App sessiya muddati tugashi yoki `403` holatida faolsizlanadi.
- Joriy platformada bajarilmaydigan Google/Telegram bog'lash tugmalari ko'rsatilmaydi; iOS Google client ID bo'lmasa Google login sozlangan deb belgilanmaydi.
- Yangilangan koddan alohida Mini App release build chiqarildi. `BUILD_VARIANT.json` uning manbasi `f521231d51fb674c7891bc4f5c5047f2a3f3985d` ekanini tasdiqlaydi.
- Yangilangan store variant Android debug APK sifatida muvaffaqiyatli kompilyatsiya qilindi; u imzolangan release artefakti emas va final paketga qo'shilmagan.

## Mini App dalillari

- Faqat Ustaxona/Kurslar yo'nalishlari, taqiqlangan eski CV deep-linki, kurs kartalari va JavaScript xatolari brauzerda tekshirildi. Natija: [BROWSER_RESULTS.json](./BROWSER_RESULTS.json).
- Qo'shimcha Chrome sinovi: 320×568 oynada kurslar, ilova ochilgandan keyingi offline navigatsiya, eski Flutter worker/keshlarini o'chirish, foydalanuvchi keshini va boshqa worker'ni saqlash. Natija: [BROWSER_EXTENDED_RESULTS.json](./BROWSER_EXTENDED_RESULTS.json).
- Skrinshotlar [screenshots/](./screenshots/) papkasida.
- Mini App paketi mustaqil statik web build; bu Telegram'ga yuklash yoki production deploy qilinganini anglatmaydi.

## Ochiq reliz to'siqlari

- Android release APK/AAB yangidan yig'ilmadi: `USTOZ_SIGNING_PROPERTIES` va `USTOZ_APPLICATION_ID` yo'q. Build skripti maxfiy kalitlarni artefaktga joylamaslik uchun build'ni to'xtatdi. Berilgan ZIP'dagi APK/AAB eski `02d44c1` kodidan bo'lib, yakuniy paketga kiritilmagan.
- Android emulyatorda “System UI isn't responding” holati qayta yuz berdi. `dumpsys`da fokus `com.android.systemui` ANR oynasida, ilovaning `MainActivity`si resumed holatda, lekin native splash oynasi qolgan. Ilovada fatal xato qayd etilmadi; shu bilan birga birinchi Flutter frame chiqmagani sababli ilovaning startup qotishini ham to'liq istisno qilib bo'lmadi. Haqiqiy Android telefon va login sinovlari bajarilmadi. Dalil: [android-systemui-anr.png](./screenshots/android-systemui-anr.png).
- iOS build qilinmadi: Xcode yo'q, Apple kirishi/sozlamalari mavjud emas, Sign in with Apple tugallanmagan va iOS Google client ID bo'sh.
- Barcha modul progressi qurilmalararo sinxronlashmagan: Notiqlik, Abituriyent va Journey'ning alohida mahalliy omborlari account server snapshot'iga qo'shilmagan. Bu talab **O'TMADI**; haqiqiy qurilmalararo sinxronlash tekshirilmagan.
- Haqiqiy Google/Telegram login, hisob bog'lash konfliktlari, ikki haqiqiy akkauntli chat/moderatsiya, CV'ni telefonda PDF ulashish, katta shrift va klaviatura bilan qurilma sinovlari bajarilmadi.

## Yangi sinov natijalari

- `flutter analyze`: xatosiz.
- To'liq Flutter test: 390 o'tdi.
- Mini App variant testi: 8 o'tdi.
- Backend/skriptlar: 167 o'tdi, 2 subtest o'tdi; 1 Starlette TestClient deprecation ogohlantirishi.
- Mini App web release build: o'tdi.
- Mini App Chrome smoke test va kengaytirilgan cache/offline sinovi: o'tdi.
- Ommaviy yangilik endpointiga faqat read-only GET: HTTP 200, 18 ta element; 4 ta Telegram manba havolasi HTTP 200; tekshirilgan tashqi rasm HTTP 206 `image/jpeg`. Production ma'lumotiga yozilmadi.
- CV eksport testlari: 10 xil PDF shablon va uzun lotin/kirill o'zbekcha matn yaratildi. Haqiqiy qurilmada yuklash/ulashish bajarilmadi.

To'liq statuslar va tekshirilmagan bandlar: [TEST_RESULTS_UZ.md](./TEST_RESULTS_UZ.md), [TEST_RESULTS.json](./TEST_RESULTS.json), [ACCEPTANCE_UZ.md](./ACCEPTANCE_UZ.md).

## Chegaralar

Production deploy, Telegram bot sozlamalari, Neon yozuvi/migratsiyasi, App Store yoki Google Play nashri bajarilmadi. Yangiliklarni ko'rish uchun yuqorida qayd etilgan GET so'rovidan boshqa production mutatsiyasi bajarilmadi. Maxfiy signing key/token ZIP'da yo'q.
