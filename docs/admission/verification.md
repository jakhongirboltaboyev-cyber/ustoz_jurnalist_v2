# Abituriyent — Esse va suhbat: integratsiya tekshiruvi

Sana: 2026-10-30. Muallif manbasi: Jahongir Boltaboyev.

## Saqlash va Git

Ish boshida Git toza, baseline `74075e986dd48ef504b9077a02563ed427d55882` edi.
Branch: `feat/admission-essay-interview-20261030`.
Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/admission_20261030/`.
Tracked source (714 fayl) tar arxivi, tekshirilgan Git bundle va SHA256 ro‘yxati bor.
Android app ma’lumotlari ham alohida `emulator-before.tar`da (61 yozuv), 0600 ruxsat bilan
saqlandi va arxiv o‘qilishi tekshirildi. Uninstall, clear-data, wipe-data ishlatilmadi.

Backend, Account, CV, Notiqlik/Suflyor modullari, Tahlilchi/O‘girish algoritmlari,
PostgreSQL, .env/telegram.env va tokenlar o‘zgartirilmadi. Yangi paket yo‘q.
GitHub push, Render deploy yoki Telegram live buildni almashtirish bu topshiriqda bajarilmadi.

## Kontent

ZIP asosiy manba. Asl `Esse va Suhbat.doc` va `Esse_va_Suhbat_toliq_matn.txt`
ZIP’dagi nusxalar bilan baytma-bayt solishtirildi: aynan bir xil.
To‘liq matn 12 bo‘limga ajratildi. Preamble va barcha bo‘limlar birlashtirilganda
asl matnni aynan tiklaydi (avtomatik test). 40 ta savol va ID takrorlanmaydi.

Muallifning janr, aforizm, uslub va suhbat haqidagi qarashlari asossiz almashtirilmadi.
Namunaviy birinchi shaxs javoblari foydalanuvchi hayoti yoki majburiy to‘g‘ri javob
sifatida ko‘rsatilmaydi. Asl matndagi tarixiy/umumlashtirilgan da’volarning barchasi
mustaqil tasdiqlangan deb e’lon qilinmaydi. Mualliflik izohi matndan alohida berilgan.

## Bosh sahifa va kurs

Bosh sahifadagi mavjud Ustaxona/Kurslar/CV tezkor tugmalari ostiga bitta ko‘k karta
qo‘shildi. Logo, kapalaklar, pastki menyu va mavjud svayp kartalari saqlandi.
Kurslar ro‘yxatining oxiriga alohida kurs havolasi qo‘shildi; eski kurslar tartibi saqlandi.

Oqim: karta → qabul qo‘llanmasi/video → bepul tanishtiruv → amaliy javob va uchta
aniq self-review mezoni → qolgan mavzular/ustaxona/trenajyor/sinov.
Qolgan mavzularni ochish uchun haqiqiy xarid mavjud deb ko‘rsatilmaydi; hozir xarid
talab qilinmaydi. To‘lov, entitlement va sertifikat berish amalga oshirilmagan.

12 mavzu: esse mohiyati, aforizm, uch xato, esse/insho, ayniyat/mantiq, pafos,
tavtologiya va to‘rtta ijodiy suhbat mavzusi hamda savollar banki.

Esse va suhbat javoblari: har bir mavzu/savol uchun alohida 20 000 belgigacha
muharrir, belgilar hisoblagichi, lokal saqlash, matnni nusxalash, o‘zini tekshirish
va saqlanmagan ish bilan chiqishdan oldin Saqlash/Qolish/Saqlamasdan chiqish dialogi.
Maslahatlar: asos, misol, izchillik va mavzuga muvofiqlikni foydalanuvchi ko‘rib chiqadi.
Matn mazmunini tushundim degan soxta AI tahlili yoki subyektiv javobga avtomatik baho yo‘q.

Sinov: bir esse + uch suhbat javobi, boshlanish vaqti saqlanadi, 60 daqiqa faqat
mashq tavsiyasi; vaqt tugashi javobni o‘chirmaydi. To‘rtta javobni saqlash va self-review
qilishdan oldin sinov yakunlanmaydi. Qayta sinov oldingi javoblarni lokal arxivda saqlaydi.
O‘tish bali/rasmiy imtihon natijasi chiqarilmaydi. Suhbat javoblari hozir matn bilan;
bu modulda yangi ovoz yozish xizmati qo‘shilmadi.

## Qabul ballari va yillik yangilash

2026/2027 yil uchun milliy test mezoni: 1-fan 93, 2-fan 63, majburiy fanlar 33,
umumiy maksimal 189. Rasmiy nashr:
https://gov.uz/oz/edu/news/view/142572 (2026-03-13).

Jurnalistika 60320100 fanlar majmuasi: kasbiy (ijodiy) imtihon + chet tili,
rasmiy jadvalning 93-qatori:
https://api-portal.gov.uz/uploads/7/2026/02/06/dce15004-a615-22cc-280a-ed288d9707ba_media_.pdf

Chegara: milliy fanlar majmuasi va umumiy maksimal ballar tekshirildi. Muayyan
OTMning aynan joriy yilgi esse/suhbat ichki ulushlari, savollari va sertifikat
imtiyozlari barcha universitetlar bo‘yicha tasdiqlangani da’vo qilinmaydi. OTMning
rasmiy ijodiy imtihon dasturini alohida tekshirish kerak. O‘zMU mezonlar sahifasi
https://qabul.nuu.uz/criteria-tastings topildi, bog‘langan PDF web vositasida timeout
qaytardi; uning mazmuni tekshirildi deb hisoblanmadi.

Ballar Dart raqamlariga tikilmagan: `assets/admission/admission_scores.json`.
Qo‘llanmadagi «Yangi yil ma’lumotini JSON fayldan yuklash» amali orqali rebuildsiz
lokal yangilash mumkin. Xuddi shu sxemadagi fayl kerak: schemaVersion=1, year,
direction, creative/foreign/mandatory/total, checkedAt, validUntil, sources.
Yig‘indi, limitlar, sana va rasmiy HTTPS domenlar tekshiriladi. Foydalanuvchi alohida
qo‘llashni tasdiqlaydi. Import elektron rasmiy tasdiq yoki imzo emas; «Mahalliy fayl,
tekshiring» yorlig‘i ko‘rinadi. Eski yil validUntil’dan keyin «Yangilash kerak» bo‘ladi.
Xato import oldingi ma’lumotni almashtirmaydi. Qabul ma’lumotlari actor bo‘yicha;
kursdan qaytganda karta qayta o‘qiladi. Avtomatik server updater qo‘shilmagan.

## Video

Kursning qo‘llanma/tanishtiruv sahifasida ikkita alohida ko‘k muqova, sarlavha va
tashqi YouTube ochish amali mavjud. Muqova Flutter widgetlari bilan chizilgan;
video kadridan olingan deb ko‘rsatilmaydi.

- https://youtu.be/hd0lVS_tsH8 — YouTube oEmbed 200, sarlavha «Ijodiy imtihon».
- https://youtu.be/KCqY1w_e_6w — YouTube oEmbed 200, sarlavha «Jurnalistika ijodiy imtihon».

Video avtomatik yuklanmaydi/ijro etilmaydi. Native’da real HTTPS tekshiruvi,
Web’da navigator.onLine va launcher xatosi bor. Offline xabar va launcher
success/failure unit testlari o‘tdi. YouTube to‘liq playback yoki browserning har
bir hudud/tarmoqdagi siyosati sertifikatlanmagan; oEmbed mavjudligi playback kafolati emas.

## Lokal saqlash va maxfiylik

Mavjud atomik FileRepository qayta ishlatildi. Native:
application-support/admission/<SHA256 actor>/progress.json.
Web: joriy originda `ustoz.admission.<SHA256 actor>`.
Guest login talab qilmaydi; account mavjud bo‘lsa backend origin + UID bilan
alohida actor olinadi. Hisoblar avtomatik birlashtirilmaydi.
Eski progress fayllari o‘qib-almashtirilmaydi yoki o‘chirilmaydi.

Qoralamalar/quiz javoblari faqat yangi lokal repositoryda. Yadroga matn, audio,
fayl yo‘li yoki shaxsiy javob nusxasi uzatilmaydi. Kelajak sxema, boshqa actor yoki
buzilgan struktura readOnly bo‘ladi; original snapshot ustiga yozilmaydi.
Disk xatosida oldingi holat qaytariladi, «saqlandi» deb ko‘rsatilmaydi.
Qurilma/browser storage o‘chirilsa lokal ma’lumot yo‘qolishi mumkin; bulut sync yo‘q.

## JourneyController bilan bog‘lanish

| Hodisa | Haqiqiy trigger | Completion? |
|---|---|---|
| admission_guide_opened | Kurs qo‘llanmasi ochilishi | Yo‘q |
| admission_quiz_completed | Uchta bilim javobi saqlangach | Bilim amaliyoti |
| essay_draft_saved | Lokal qoralama yozilishi muvaffaqiyatli bo‘lgach | Yo‘q |
| essay_practice_completed | Esse mashqi yoki to‘liq sinov aniq yakunlangach | Amaliyot |
| interview_practice_completed | Javob va uch self-review mezoni saqlangach | Amaliyot |
| admission_lesson_completed | Mavzu javobi va self-review bilan aniq yakunlash | Dars |

Yadro faqat ID, actor, vaqt va bilim quiz’i uchun correctAnswers/questionCount
sonlarini oladi. Bu imtihon yoki subyektiv esse reytingi emas. Bir xil qoralama,
bir xil quiz javobi va allaqachon tugagan dars qayta sanalmaydi.

Planner: tugallanmagan qoralama → davom ettirish; bilim savoliga mos
mustahkamlash → oldingi darslar; haqiqiy dars yakuni → keyingi mavzu/suhbat mashqi.
Bepul tanishtiruv bajarilmasdan yopiq mavzu tavsiya qilinmaydi.
«Esse va suhbat» modul aloqasini alohida o‘chirish mumkin; lokal kursning o‘zi ishlayveradi.
Kuniga bitta asosiy karta, dismiss/hide va boshqa modullar prioritetlari saqlandi.
Professional CV ball qo‘shilmadi.

## Sinovlar va amaliy qamrov

- Flutter analyze: yakuniy logda No issues found.
- Flutter unit/widget: 277/277, shundan yangi admission testlari 16.
- Android integration: yakuniy native offline oqim **1/1 o‘tdi** (01:23).
- Haqiqiy diskda qoralama va dars holati qayta ochildi; bu OS process-kill emas,
  yangi controller/widget/host instance orqali real file restore tekshiruvi.
- Android test maxsus alohida fixture repositorydan foydalanadi. Undagi matnlar
  test ekanligi aniq yozilgan; haqiqiy foydalanuvchi natijasi sifatida ko‘rsatilmaydi.
- 320px widget muharrir tekshiruvi, eski Notiqlik/Suflyor/Tahlilchi/O‘girish/CV/Account
  regressiyalari umumiy suite’da o‘tdi.
- Dastlab yangi kurs kartasi eski kursdan oldinga qo‘yilganda 800×600 testda eski
  kurs off-screen bo‘ldi. Eski kurs tartibi saqlandi; navigation 12/12 va butun
  suite qayta o‘tdi. Dastlabki muvaffaqiyatsiz tekshiruvlar pass deb sanalmadi.
- Flutter Web release build izolyatsiyadagi temp katalogda muvaffaqiyatli yig‘ildi.
- Android eski SDK XML v4/v3 moslik warning’i bo‘ldi, buildni to‘xtatmadi; SDK tizim
  sozlamalari o‘zgartirilmadi. iOS qurilma/build testi bajarilmadi.
- JSON import model/saqlash unit testlangan. Native file-picker dialogini inson
  orqali tanlash va Safari/Telegram brauzerida yangi kurs oqimi alohida qoladi.
- Maxfiylik skanida yangi/o‘zgargan fayllarda token, private key yoki credential URL yo‘q.

Skrinshotlar: docs/screenshots/admission/ — haqiqiy Android integratsiya oynalari.
Fayllar: files.txt. Natijalar: result.json. Lokal commit ID Git tarixida va yakuniy
foydalanuvchi hisobotida (commit o‘z hashini ichiga yozmaydi).

Yakuniy oddiy `lib/main.dart` Android debug APK ham muvaffaqiyatli yig‘ildi.
Testdan so‘ng `adb install -r` bilan qaytarilib ochildi; emulyatorning Wi-Fi/mobile
data yoqilgan holati tiklandi. Telefon foydalanuvchi ma’lumotlari tozalanmadi.

Oddiy main.dart APK’da asosiy bosh sahifa va yangi karta ham vizual tekshirildi
(`05-main-home.png`). Emulyatorning sovuq debug ishga tushishi sekin bo‘ldi;
Dart isolate ishlashi va asosiy widgetlar yuklanganligi tekshirildi, ma’lumot
o‘chirish yoki Account kodini o‘zgartirish talab qilinmadi.
