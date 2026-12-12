# Account Core 1A qurilma sinovi

2026-12-12 kuni foydalanuvchi jismoniy qurilma mavjud emasligini bildirdi. So‘ralgan Redmi Note 12 sinovi Android Studio emulatori bilan almashtirildi. Jismoniy Android Google login, logout, restore, offline/online, A/B izolyatsiya va 1.2.x signed upgrade sinovlari BLOCKED deb belgilanadi. iOS va ikki haqiqiy klient E2E sinovi NOT RUN.

Avvaldan mavjud artefaktlar: debug APK 116 158 005 bayt, release AAB 93 149 588 bayt. Ular ushbu checkpoint build’lari sifatida hisoblanmagan. Biror production ilova o‘rnatilmadi va qurilma ma’lumoti o‘chirilmadi.

Birinchi checkpoint’dan uchta Android ABI bilan debug APK yig‘ildi: 201 763 925 bayt. Oldingi debug artefaktida Flutter native kutubxonalari asosan x86_64 uchun bo‘lgan. Birinchi checkpoint APK’sida arm64-v8a va armeabi-v7a native bo‘limlari mos ravishda 54 166 736 va 33 207 908 siqilgan bayt. x86_64 native bo‘limi ikkala artefaktda 40 183 248 bayt. Shu sabab to‘liq APK hajmidagi farqni Account Core kodining sof hajmi deb baholab bo‘lmaydi. Yangi ilova dependency’si kiritilmagan.

## Android Studio emulatori

AVD: `Ustoz_Jurnalist_API_36`, model `sdk_gphone64_x86_64`, Android 16 (API 36). Emulator read-only va snapshot yozmasdan ishga tushirildi. Test APK: `com.example.ustoz_jurnalist`, 1.2.1 (6). APK imzosi tarixiy debug OAuth sertifikati daliliga mos tushdi. Production imzo va paket uchun bu natija qo‘llanmaydi.

`9df4538` toza checkout universal debug APK: 201 765 169 bayt, SHA-256 `37e5911b1b8ae0ca6bcc58a2b8b7ae54318ae528cf436119a3e14003150fe074`. Izolyatsiyalangan OAuth sinov APK: 201 764 929 bayt, SHA-256 `efdbd2f4cd0c872da801e7dfcd49574a08c59b89987f8bb9a9bc75b6cfa0e5ca`.

Sinov serveri faqat loopback orqali tinglaydi. Google ID tokeni mavjud real kutubxona verifieriga boradi. Server vaqtinchalik SQLite va amaldagi lokal TLS sertifikatidan foydalanadi. Hostdagi TLS /health muvaffaqiyatli. Bu host tekshiruvi hisob tanlanganini yoki Google token tasdiqlanganini ko‘rsatmaydi. Emulator tekshiruv boshida Google hisoblari soni 0 edi.

OAuth APK o‘rnatilib, ilovaning Google tugmasi orqali Android Google Play Services `CredentialChooserActivity` ochildi. Native oqim shu oynadan oldin loopback HTTPS health tekshiruvini bajaradi. Hisob tanlash uchun loyiha egasiga topshirildi.

### Emulator regressiya yo‘llari

- Abituriyent testida test endi sahifadagi haqiqiy checkboxlarni bosib, faollashgan yakunlash tugmasini kutadi. Retry’da esse yakunlandi va qayta ochildi, suhbat ssenariysi hamda fixture ma’lumotlar ajratilishi PASS bo‘ldi (`/private/tmp/ustoz-emulator-admission-retry.log`).
- Journey sinovida Tahlilchi bazasi asinxron yuklanishini kutish qo‘shildi. Headless Android 16 API 36 AVD (`Ustoz_Language_V1_Test_20261102`, emulator-5556) guest/recommendation/progress/Notiqlik/Tahlilchi/O‘girish/Suflyor oqimini bajardi: `JOURNEY_DEVICE:PASS` (`/private/tmp/ustoz-emulator-hostgpu-regressions.log`).
- Shu emulatordagi Suflyor scroll up/down/left/right va lokal screenshot PASS. Native `RECORD_AUDIO` oynasida “While using the app” tanlangach haqiqiy 46,783 baytli OGG yozuvi yaratildi va qayta ijro qilindi; SAF orqali Downloads’ga saqlandi va Android share sheet ochildi. Hech qanday recipient tanlanmadi. Ssenariy to‘liq PASS (`/private/tmp/ustoz-emulator-suflyor-device.log`).
- ADB orqali permission prompt’ni ko‘rish va aniq test ilovasiga “While using the app” berish zarur bo‘ldi; keyingi yozuvda emulator audio input real fayl yaratdi. Bu debug emulator sinovi production device mic quality’ni tasdiqlamaydi.

## Kutilayotgan foydalanuvchi amali

Google Play Services hisob tanlash oynasi `Ustoz_Jurnalist_API_36` emulatorda ochiq. Haqiqiy provider sinovini davom ettirish uchun foydalanuvchi o‘z test Google hisobida emulatorda tasdiqlashi kerak; parol va 2FA kodi chatda so‘ralmaydi. Hozircha lokal auth test DB’da session yaratilmagan. Hisob tasdiqlanmaguncha Google E2E bloklangan.

## Chegaralar

Emulator natijalari debug build, Android 16 API 36 va lokal synthetic backend bilan olingan. Ular production imzosi, haqiqiy Play Store install/update, Redmi Note 12 apparati yoki real provider javobini isbotlamaydi. Hech bir qurilma yoki cloud infratuzilmasi o‘zgartirilmadi.
