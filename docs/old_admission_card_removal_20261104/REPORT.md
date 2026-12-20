# Eski Bosh sahifa kartasini olib tashlash — 2026-11-04

Kod va GitHub/Render Live commit: **4352c21cacf53aebda79448938d4ca9afcd776e1**. Branch: `feat/home-feed-promo-20261104`. Render deploy: `dep-dblg40u417fc738f5970`, Live 15:01:05 Toshkent vaqti. GitHub CI: https://github.com/jakhongirboltaboyev-cyber/ustoz_jurnalist_v2/actions/runs/41810702122 — success.

## Aynan nima o‘chirildi

- `lib/features/home.dart`: eski `AdmissionHomeCard` chaqiruvi va uning importi.
- `lib/features/admission/page.dart`: `AdmissionHomeCard`, uning state widgeti va faqat u ishlatgan `loadCardScores`.
- `assets/admission/bosh_sahifa_kartasi.json`: boshqa kod foydalanmagan eski karta metadata’si.
- Integratsiya testidan shu eski kartani mount qilish va eski tugmani bosish qismlari. Dars, qoralama, progress va 40 savolli mashq sinovlari saqlandi.

`Visibility`, `Offstage`, `SizedBox.shrink` bilan yashirish qo‘shilmagan. Git tarixi qayta yozilmagan, force push yoki reset ishlatilmagan. O‘zgarish commitida faqat 7 tegishli fayl bor.

## Nima o‘zgarmadi

Yangi promo, 30 kartali vertikal lenta, kunlik test, CV, 10 jurnalist registri va barcha yangi kurs fayllari saqlandi. Esse/Suhbat, 40 savol va foydalanuvchi progressi o‘zgarmadi. Umumiy `loadScores`, `ScoreSummary` va `admission_scores.json` mavjud kursning ichki qo‘llanmasida ham ishlatilgani uchun saqlandi. Shu sababli 2026/2027 va 60320100 umumiy ma’lumot faylida bor; ular Bosh sahifa kartasini qayta yaratmaydi. Eski sarlavha/tugma qolgan test satrlari faqat `findsNothing` regressiya tekshiruvlaridir.

Kursning `loadScores()`dan fayl oxirigacha bo‘lgan barcha kodi oldingi holatga bayt darajasida teng: SHA-256 `b171d6e14f100e03cc44c3a65d0d7d5ca85b1e305b56b5b16f94c19a4e5a4002`. Qolgan himoyalangan fayllar o‘zgarishsiz. Neon, backend, Google va Telegram konfiguratsiyalari o‘zgartirilmadi.

## Tekshiruv dalillari

- `flutter analyze`: PASS.
- `flutter test`: **314 PASS**.
- `flutter build web --release --no-web-resources-cdn`: PASS, yangi alohida `/private/tmp/ustoz-remove-old-block-web` katalogida. Xavfsiz bootstrap/worker post-build tekshiruvi PASS.
- Qo‘shimcha to‘liq mobil Home render testi PASS (vaqtinchalik test fayli ilovaga qo‘shilmagan).
- Eski sarlavha va eski tugma matni oldingi buildda bor, yangi lokal va jonli `main.dart.js`da yo‘q.
- Jonli `/` va `/ready`: 200. Eski karta asseti: 404. Deploydan keyingi app error loglari: 0.
- Botning mavjud Mini App menyusi shu Render origin’iga yo‘naltirilganligi faqat o‘qish orqali tasdiqlandi; bot sozlamalari o‘zgarmadi.

## Skrinshotlarni to‘g‘ri talqin qilish

`live-chrome-home.png` — CUA jonli release URL’li Chrome oynasini tanlagan paytda olingan haqiqiy skrinshot. Quick service’lardan keyin eski balli karta yo‘q, yangi lenta ko‘rinadi. Bu Telegram-native E2E skrinshoti deb e’lon qilinmaydi.

`mobile-home-flutter-render.png` — shu aniq kodning 390×920 o‘lchamdagi haqiqiy Flutter widget renderi; yangi promo ko‘rinadi va eski karta yo‘qligi test bilan tekshirilgan. Bu jonli Telegram skrinshoti sifatida ko‘rsatilmaydi.

**Ochiq cheklov:** Telegram Mini App ichidagi mustaqil yakuniy E2E tasdiqlanmadi: native tugmani bosish vositasi `noWindowsAvailable`, brauzer ulanishi esa `browser access host unavailable` xatosini berdi. Telegram profilidagi Main Mini App yoqilmagan (`getMe` faqat o‘qish tekshiruvi), mavjud bot menyusi orqali ochish kerak. Buni chetlab o‘tish uchun bot yoki tizim sozlamalari o‘zgartirilmadi. Qabul shartining aynan Telegram-native qismi to‘liq bajarildi deb da’vo qilinmaydi.

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/home_feed_20261104_145019/project.tar.gz`, 2552 fayl hash bilan tekshirilgan. Avvaldan saqlanmagan fayllar saqlab qolindi. Ushbu hisobot va skrinshotlar lokal tekshiruv artefaktlari; source commit va GitHub/Render versiyasi yuqoridagi o‘zgarmagan commitdir.
