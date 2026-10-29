# Notiqlik: 5 dars va mustaqil Suflyor ekotizimi

2026-10-29. Asos: foydalanuvchi taqdim etgan `Ustoz_Jurnalist_Notiqlik_Work_Paket_v2.zip`.
`WORK_START_HERE.md`, barcha darslar, ekotizim va ochiq qarorlar o‘qildi.
Paketning matn/JSON manbalari `docs/notiqlik/package/`da o‘zgartirilmagan holda saqlandi.

## Saqlash va chegaralar

- Branch: `feat/notiqlik-20261029_115329`. Commit/push/deploy bu vazifada bajarilmadi.
- Ish boshlanishida oldingi Suflyor kodi commit qilinmagan edi. Uni ham o‘z ichiga
  olgan verified source arxiv + Git bundle: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/notiqlik_20261029_115329/`.
- `working-source.tar.gz`, Git bundle va SHA-256 manifest tekshirildi. Source arxiv
  ignored `.env` va qurilma xotirasining o‘rnini bosmaydi.
- Native sinovdan oldin `emulator-data-verified.tar` app_flutter/files/shared_prefs
  bo‘yicha to‘liq o‘qilib tekshirildi (18 entry, tar exit 0). U app-private ma’lumot
  tutishi mumkin: 0600, Git tashqarisida. Oldingi ikki sekin nusxa urinishining
  timeout fayllari tasdiqlangan zaxira hisoblanmaydi.
- Native testlarda doimo `--no-uninstall`; mavjud app, foydalanuvchi ma’lumotlari
  va jismoniy telefon o‘chirilmaydi. Test profili alohida guest identifikatorida.
- Backend, PostgreSQL/Neon, `.env`, `telegram.env`, Google OAuth, pastki
  navigatsiya, Ustaxona ikonkalari, CV va mavjud 36 mavzuli katalog o‘zgartirilmadi.
  Akkaunt sahifasiga faqat logout’da lokal eslatmani bekor qilish va tasdiqlangan
  delete-account’dan keyin shu akkauntning Notiqlik lokal fayllarini o‘chirish qo‘shildi.
  Eslatma xatosi logout’ni bloklamaydi.

## Kirish yo‘llari

- Kurslar → Jurnalistika — ilk qadam → Notiqlik → aynan 5 dars.
- Bosh sahifa → Ustaxona → Suflyor → ikki ixtiyoriy rejim.
- Oddiy Suflyor: kurs yoki audio saqlashga majbur emas; avvalgi yozuvlar joyida.
- Birinchi audio: alohida rozilik + o‘qiladigan matn → Suflyorda yozish → yozuvni
  profilga biriktirish → Notiqlik sahifasini avtomatik ochish. Darslar avtomatik
  tugallanmaydi. Kursdan orqaga qaytish yoki davom etmaslik mumkin.
- Profil → Notiqlik — mening yo‘lim: progress, lokal audiolar, AM/PM qaydlari,
  ixtiyoriy eslatma va shaxsiy ma’lumotlarni o‘chirish.

## Darslar

1. Nutq mashqlari: 5 ta o‘zgartirilmagan PNG, xavfsiz qisqa ko‘rsatma, oldingi/
   keyingi, har biri uchun mustaqil “Bajardim”, 0/5–5/5 progress va tashqi video.
2. Nafas: yuqorida asl rasm, tagida kattalashuvchi/kichrayuvchi 8/5 taymer.
   Monotonic foreground clock, pauza, davom ettirish, stop/reset; faqat to‘liq
   13 soniyalik sikl tugagandagi mahalliy kunga yoziladi. Fon holati va 2 soniyadan
   katta kadr uzilishida xavfsiz pauza; yo‘qotilgan vaqt soxta siklga aylanmaydi.
3. Talaffuz: barcha 17 set, barcha ko‘p satrli qatorlar, asl `BE-PI` va `...`
   saqlangan. Cho‘zib/tez qo‘shib, bo‘g‘inlarni yoritish, tezlik, pauza va progress.
4. Ifodali o‘qish: ikki asl namuna, o‘z jumlasi, so‘z chegarasiga `/` qo‘yish va
   olib tashlash, ketma-ket bo‘laklarni yoritish; faqat namunalarga solishtirish.
5. Qisqartma/so‘z: barcha 22 kartochka, kengaytma va manbadagi o‘qish, bo‘g‘in
   highlighting va “Bajardim”. `iPhone` alohida brend nomi deb ko‘rsatiladi.
   Tahrirlanmagan talaffuz variantlari rasmiy yagona etalon sifatida belgilanmaydi.

Barcha darslar offline. Tashqi YouTube video uchun internet kerak; avtomatik
video yuklab olish yo‘q. Aniq URL `https://youtu.be/LkTNu_aWsMc`; web tekshiruv
vositasi videoni ola olmadi, shuning uchun video kontenti/mavjudligi tasdiqlangan
hisoblanmaydi. UI havolani tashqi ilovada ochadi va xatoni ko‘rsatadi.

## Ma’lumot va maxfiylik

Notiqlik uchun server snapshot’iga qo‘shilmaydigan alohida schemaVersion=1
repository. Akkaunt kaliti backend origin + account UID, mehmon kaliti guest ID;
SHA-256 katalog nomi. Native: application-support/notiqlik/<scope>/progress.json
va audio/. Web: origin-local `ustoz.notiqlik.<scope>` kaliti.

Atomic write va avvalgi nusxa uchun mavjud FileRepository ishlatiladi. Buzilgan
ma’lumotda yozish bloklanadi, asl nusxa ustiga yangi bo‘sh progress yozilmaydi.
Baseline/final audio oddiy Suflyor audio papkasidan ajratilgan. Faqat shu task’da
yangi yozilgan va valid headerli, o‘z store’iga tegishli audio rozilik bilan
baseline/finalga biriktiriladi. Tugallanmagan/recovered audio avtomatik baseline
qilinmaydi. Baseline qayta yozib almashtirilmaydi; hamma Notiqlik shaxsiy
ma’lumotlarini o‘chirish imkoniyati muddat bilan bloklanmaydi.

Matn, format, davomiylik, yaratilgan vaqt, consentVersion=1 va yozuv turi
saqlanadi. Local URI, audio va script serverga yuborilmaydi. Guest/account
ma’lumotlari avtomatik qo‘shilmaydi. Boshqa qurilmaga sync bu bosqichda yo‘q.

Native audio avvalgi Suflyor recorder’idan: Android encoder qo‘llasa haqiqiy
OGG/Opus, aks holda AAC/M4A; iOS AAC/M4A. Soxta `.ogg` kengaytma yo‘q.
10 daqiqa limiti monotonic clock’da; OS scheduler/encoder yakunlashi sabab
sample-aniq 600.000 soniyalik kesish kafolati emas. Faqat qizil tugma mikrofonni
so‘raydi. Matn va ovoz mustaqil. Kutubxonada playback, nomlash, native save va
share. Serverga majburiy yuborish yo‘q. Tashqi eksport nusxalari app-data delete
bilan avtomatik o‘chmaydi; UI buni aytadi.

## 30 kun va eslatmalar

Baseline saqlangan lokal sana boshlanish bo‘ladi. Final gate: kamida 30 mahalliy
kalendar kun + barcha 5 dars. 60/60 qattiq talab qo‘yilmadi. AM/PM qaydlari
faqat foydalanuvchi o‘zi bosganda va ayni kundagi slot bo‘yicha bir marta yoziladi.
Final uchun baseline matni oldindan ko‘rsatiladi, foydalanuvchi tahrir qilishi
mumkin; bitta majburiy matn yoki sun’iy AI ball kiritilmadi.

Ertalab/kechqurun vaqtlar oldindan majburan tanlanmaydi. Foydalanuvchi tanlab,
rozilik tugmasini bosgandagina OS notification permission so‘raladi. Rad etish
kursni bloklamaydi. Eng ko‘pi 60 ta shaxsiy ma’lumotsiz, bir martalik eslatma;
30 kundan keyin cheksiz davom etmaydi. Android inexactAllowWhileIdle: aniq
daqiqada yoki batareya cheklovlari ostida yetkazish kafolati yo‘q. Android reboot
receiver bor. Kurs/profil qayta ochilishi va foreground qaytishida IANA timezone
qayta olinib reja yangilanadi; ilova umuman ochilmagan paytda vaqt zonasi
almashishini darhol qayta hisoblash kafolati yo‘q. iOS foreground delegate
qo‘shildi, request flags startup’da false. iOS pending limitini hisobga olgan
60 ta maksimum; boshqa ilova modullarining kelajakdagi notification kvotasi
bilan alohida muvofiqlashtirish kerak bo‘lishi mumkin.

## Kontent tahriri

Olti asl PNG byte-to-byte saqlandi; SHA-256 manifest va testlar bilan tekshirildi.
Tibbiy asossiz gaplar yangi tasdiqlangan tavsiyaga aylantirilmadi. Yuz/jag‘ni kuch
bilan harakatlantirish, og‘riqqa chidash, ko‘krakka urish tavsiya qilinmaydi.
8/5 universal tibbiy norma sifatida ko‘rsatilmaydi. Rasmning o‘zidagi matnni
avtomatik o‘zgartirish yoki yangi rasm chizish bajarilmadi.

Ehtiyotkor nafas olish va noqulaylikda to‘xtash bo‘yicha tekshirilgan manbalar:
- https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/
- https://www.nhsinform.scot/healthy-living/mental-wellbeing/breathing-and-relaxation-exercises/tips-for-doing-breathing-and-relaxation-exercises/

Talaffuz kartalari tilshunos tomonidan etalon audio bilan tasdiqlanmagan.
Asl kontent shu holicha, tekshirilmagan variant yorlig‘i bilan berildi.
TTS, onlayn AI, pullik xizmat, avtomatik baholash yoki CV ball qo‘shilmadi.

## Tekshiruvlar

- `flutter analyze`: xatosiz (yakuniy qayta tekshiruv logi alohida).
- `flutter test`: 223/223, ulardan 22 yangi Notiqlik testi.
- Backend: 126/126, mavjud Starlette/httpx deprecation warning; runtime .venv’da
  pytest yo‘q, oldindan mavjud ajratilgan test venv ishlatildi.
- Android debug build muvaffaqiyatli. Native integration test va odatiy main.dart
  APK alohida; test entrypoint yakunda odatiy ilovaga qaytariladi.
- Web release alohida `/private/tmp/ustoz-notiqlik-web/` nusxada yig‘ildi. Birinchi
  izolyatsiya urinishida mavjud til assetlari ko‘chirilmagani uchun bundling
  to‘xtadi; ular nusxaga qo‘shilgach build o‘tdi. Manba til bazasi o‘zgarmadi.
- 6 original PNG hash, 17 setning barcha satrlari, 22 kartochka, 8/5/13 vaqtlar,
  fon/uzilish/pauza, kalendar 29/30 kun, AM/PM dublikatlar, baseline/final
  invariantlari, disking full yozish xatosi, account scope va delete-all, timezone/
  DST, 320×700 va 844×390 katta matnda layout tekshirildi.
- Haqiqiy 30 kun kutish va real 10 daqiqalik audio yozish bajarilmadi; gate/limit
  tezlashtirilgan yoki boshqariladigan test clock’larda tekshirildi.
- To‘liq Xcode yo‘q: iOS build, mikrofon, saqlash/ulashish va eslatmaning real
  yetib kelishi tekshirildi deb hisoblanmaydi. Native package target/plist
  talablari tekshirildi; real iPhone sinovi qoladi.
- Telegram/Web’da darslar va matn Suflyori bor; avvalgi platforma cheklovi
  saqlangan: browser audio recording/baseline va OS mahalliy eslatmalari yoqilmagan.

## Haqiqiy Android natijalari

API 36 `emulator-5554`, 1080×2400. Barcha sinovlarda `--no-uninstall`.
Sinovning dars/audio bosqichlarida faqat emulator Wi-Fi/mobile data o‘chirildi;
MacBook va lokal server tarmog‘iga tegilmadi. Yakunda emulator tarmog‘i dastlabki
holatiga qaytarildi.

| Funksiya | Natija |
|---|---|
| Home → Ustaxona → Suflyor rejimlari → Notiqlik | Native ishladi |
| 1-dars, beshta mashq va yakunlash | Native o‘tdi |
| 2-dars, haqiqiy 8/5 nafas sikli va yakunlash | Native o‘tdi |
| 3-dars, barcha 17 set va yakunlash | Native o‘tdi |
| 4-dars, o‘qish/highlight va yakunlash | Native o‘tdi; bo‘laklash mantiqi unit testlarda ham |
| 5-dars, barcha 22 kartochka va yakunlash | Native o‘tdi |
| Lokal progress qayta repository’dan o‘qish | Native o‘tdi |
| Rozilik + qizil tugma orqali mikrofon | Native o‘tdi |
| Haqiqiy OGG/Opus header, qisqa yozuv, playback/davomiylik | Native o‘tdi |
| Birinchi audioni profilga saqlash → kurs avtomatik ochilishi | Native o‘tdi |
| Erta final audio ochilmasligi | Native o‘tdi; 29/30 kun va 5 dars unit testda |
| Notification permission + kelajak reja/pending + bekor qilish | Native o‘tdi |
| Telefon save-file dialogida haqiqiy audio eksport | Native o‘tdi |
| OS share sheet ochish va jo‘natmasdan yopish | Native o‘tdi; hech bir kishiga fayl yuborilmadi |
| Shu test profilining lokal ma’lumotlarini o‘chirish | Native o‘tdi |

Native urinishlar haqida: dastlab kadr/rasm yuklanishi tugmasining joyini
siljitishi aniqlandi; asl rasmlar uchun oldindan aspect ratio bilan joy ajratildi.
Keyingi urinishda besh dars va real audio o‘tdi, lekin test skripti maxsus fullscreen
back tugmasini standart AppBar deb qidirdi. Test OS back event’ga tuzatildi;
qolgan audio/profil/notification/save/share qismi `NOTIQLIK_AUDIO_ONLY=true`
bilan alohida qayta bajarilib **1/1 All tests passed** bilan tugadi. Bu alohida
urinish besh darsni qayta bajargan deb ko‘rsatilmaydi; ularning oldingi native
`LESSON_OK:1..5` bosqichlari saqlangan. Dastlabki xato urinishlar yashirilmadi.

Eslatmaning 30 kun davomida real yetib kelishi, OS force-stop/haqiqiy reboot,
real iPhone, fizik telefon qo‘ng‘irog‘i va haqiqiy 10 daqiqalik uzluksiz yozuv
bu sessiyada sinalmadi. iOS/mobil OS cheklovlari yuqorida qayd etilgan. Lokal
kalendar foydalanuvchining qurilma vaqtiga bog‘liq; bu server tasdiqlagan sertifikat
va anti-cheat hisob emas. Eslatmalar yuborilishining aynan daqiqasi kafolatlanmaydi.

## Skrinshotlar va fayllar

`docs/screenshots/notiqlik/` ichida 9 ta haqiqiy native Android PNG:

1. `01-suflyor-modes.png` — mustaqil/birinchi audio tanlovi.
2. `02-course.png` — besh dars katalogi.
3. `03-lesson-1.png` — asl birinchi mashq rasmi.
4. `04-lesson-2.png` — asl nafas rasmi va taymer.
5. `05-lesson-3.png` — bo‘g‘in trenajyori.
6. `06-lesson-4.png` — gap bo‘laklash.
7. `07-lesson-5.png` — talaffuz kartochkasi.
8. `08-audio-recording.png` — haqiqiy yozuv taymeri bilan Suflyor.
9. `09-private-profile.png` — rozilik bilan saqlangan birinchi test audio.

Rasmlar native kadr tayyor bo‘lgach olingan, host’ga ko‘chirilib vizual ko‘rildi;
widget-test renderlari yoki dizayn maketlari emas. Audio-only profil screenshot’ida
0/5 ko‘rinishi o‘sha alohida audio test fixture’iga tegishli; dars natijalari bilan
aralashtirilmagan.

Manba o‘zgarishlarining vazifa boshidagi verified source arxiviga nisbatan aniq
ro‘yxati: `docs/notiqlik/changed-files.txt`. Asosiy yangi kod:
`lib/features/notiqlik/{model,content,controller,session,pages,lesson,storage*,reminders}.dart`;
mavjud Suflyorga faqat dars matnini oldindan berish qo‘shildi. Kurslar, home va
profilga yangi modulga yo‘l qo‘shildi. Native notification setup Gradle/manifest,
statik notification glyph va iOS AppDelegate’ga kiritildi. Oltita original asset,
to‘rtta kontent JSON, provenance hujjatlari va unit/native testlar qo‘shildi.

Yakuniy odatiy APK: `build/app/outputs/flutter-apk/app-debug.apk`.
Izolyatsiyadagi yakuniy Web release: `/private/tmp/ustoz-notiqlik-web/build/web/`.
Ishlayotgan Telegram serverining `build/web` katalogi ushbu bosqichda yangi build
bilan almashtirilmadi; bot yoki hostingga deploy bajarilmadi.


Yakun: normal `lib/main.dart` APK qayta yig‘ildi va `adb install -r` **Success**
bilan o‘rnatildi; `.MainActivity` ishga tushirildi. Test entrypoint qoldirilmadi.
Final Web build’ning barcha Dart fayllari asosiy loyiha bilan byte-to-byte bir xil.
Vazifa boshidagi source nusxasiga nisbatan 67 ta yangi/o‘zgargan fayl, **0 ta
o‘chirilgan asl fayl**. Yakuniy `git diff --check` toza, staged fayl yo‘q.
