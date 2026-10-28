# Bosh sahifa: Ustaxona — Kurslar — CV

2026-10-29. Faqat bosh sahifaning tezkor xizmatlar bloki o‘zgartirildi.

## Kod va navigatsiya

- `lib/features/home.dart`: eski 2×2 xizmat kartalari o‘rniga bitta qatorda
  Ustaxona, Kurslar, CV. Mavjud `AnalysisPage`, `TranslationPage`, `CvPage` va
  Kurslar tabiga mavjud callback ishlatiladi. Core faoliyat tracking chaqiruvlari
  saqlandi; xizmatlar algoritmiga o‘zgartirish yo‘q.
- `lib/features/workshop.dart`: haqiqiy 2×2 mini widget grid, umumiy ikonka/rang
  tizimi, WorkshopFolderPreview, WorkshopFolderOverlay, WorkshopServiceTile.
  Standart Flutter Dialog/Fade/Scale animatsiyasi va yengil blur ishlatiladi;
  yangi paket yo‘q. Reduced-motion sozlamasi hisobga olinadi.
- Papka yopilishi: tashqariga bosish, close, Android Back, Escape. Modal natijasi
  qaytgachgina Tahlilchi/O‘girish ochiladi. Suflyor faqat “Suflyor — tez orada”
  SnackBar; uning sahifasi, mikrofon, audio yoki scroll funksiyasi yaratilmagan.
- Logo, shior, kapalak, svayp kartalari, kunlik test, Fake News, TOP-5 va pastki
  beshta navigatsiyaning kodi saqlangan. Overlay yopilishi carousel holatini saqlaydi.

## Avtomatik tekshiruv

- `flutter analyze`: No issues found.
- To‘liq `flutter test`: **171/171** o‘tdi (oldingi 160 + yangi 11).
- Carousel oldindan Fake News kartasiga o‘tkazilgan kuchaytirilgan overlay testidan
  keyin `flutter test test/workshop_navigation_test.dart`: **11/11** qayta o‘tdi.
- Yangi testlar: 3 ta teng shortcut, ko‘rinadigan 3 mini-ikonka, modal ochilishi,
  4 xil yopish, mavjud Tahlilchi/O‘girish/CV sahifalari, Kurslar tabiga o‘tish,
  Suflyor xabari, carousel va 5 ta pastki bo‘lim, 320/390/768 px × 1.0/2.0 text scale.
- `flutter build apk --debug`: muvaffaqiyatli. SDK XML versiyasi 3/4 mosligi haqida
  Android command-line tools ogohlantirishi bor; buildni to‘xtatmadi. Tizim SDK’si
  bu topshiriqda yangilanmadi.

## Saqlash va chegaralar

Yangi branch: `feat/home-workshop-20261029_004105`.
Lokal zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/home_workshop_20261029_004105/`.
`history.bundle` — barcha Git tarixi, `tracked-source.tar.gz` — o‘zgarishdan oldingi
tracked fayllar. Bundle va arxiv tarkibi tekshirilgan, `sha256.json` mavjud.
Ignored runtime secrets, generated build va qurilmadagi shaxsiy ma’lumotlar bu
source zaxirasiga kiritilmagan va o‘zgartirilmagan.

Backend, PostgreSQL/Neon, Google OAuth, Telegram, AI yadro, CV/LEGO, reyting,
darslar va Fake News mexanikasi tahrirlanmadi. GitHub push yoki deploy qilinmaydi.

## Haqiqiy Android tekshiruvi

Mavjud `Ustoz_Jurnalist_API_36` AVD’da `adb install -r` bilan app yangilandi;
userdata o‘chirilmagan. Sovuq yuklanishda emulyator System UI ANR holatiga tushdi.
Snapshot yuklamasdan qayta ishga tushirish va System UI tiklanishidan keyin
haqiqiy app bosh sahifasi va ochilgan Ustaxona ko‘rinishi vizual tekshirildi.
Test launch’da Impeller o‘chirildi; bu faqat launch extra, manifest yoki app
sozlamasiga o‘zgartirish emas. Android Back papkani yopib bosh sahifaga qaytardi;
kunlik test sahifasi ham mavjud yo‘li bilan ochildi. Emulyatordagi UI kechikishi
sabab harakatdan darhol olingan kadr ba’zan oldingi holatni ko‘rsatdi; yakuniy
skrinshotlar alohida olinib, vizual tekshirildi. Emulator muammosi app testlarining
muvaffaqiyati bilan yashirilmaydi. iOS qurilmasida sinov bajarilmadi.


Vizual tekshirilgan, tahrirlanmagan Android skrinshotlari (1080×2400):
- `docs/screenshots/workshop/01-home-android.png` — bosh sahifa.
- `docs/screenshots/workshop/02-workshop-closed-android.png` — qaytilgan yopiq papka.
- `docs/screenshots/workshop/03-workshop-open-android.png` — ochilgan papka.

Backend/algoritm kataloglari diff’da yo‘q; maxfiy env, lokal runner va bot
nazorat summalari o‘zgarmagan. Yakuniy commit faqat ushbu UI, uning widget
testlari, tekshiruv hisobotini va uchta Android skrinshotini o‘z ichiga oladi.
