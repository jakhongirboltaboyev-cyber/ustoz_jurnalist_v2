# USTOZ JURNALIST — NOTIQLIK 5 DARSI + SUFLYOR EKOTIZIMI

## Work uchun birinchi o‘qiladigan hujjat
Bu ZIP **talablar, kontent va ORIGINAL foydalanuvchi tanlagan rasmlarning paketidir**. Bu mavjud Flutter ilovasiga avtomatik o‘rnatilgan kod emas. Avval loyihani o‘rganib, foydalanuvchi bilan bosqichma-bosqich integratsiya qilinadi.

**Baza loyiha:** `/Users/macbookpro/Documents/ustoz_jurnalist_v2` (faqat Work shu Mac'da ko‘ra olsa). Mavjud fayllarga tegishdan oldin git status, mahalliy backup va testlar. Dizayn, navigatsiya, 36 mavzuli umumiy kurs, xususiy ma'lumotlarni saqlash. Yangi darslar `Notiqlik` yo‘nalishining AYNAN 5 ta mavzusi.

## Navigatsiya sxemasi
Bosh sahifa -> Ustaxona -> Suflyor (universal mustaqil vosita)
Kurslar -> Jurnalistika — ilk qadam -> Notiqlik -> 1..5-dars
Suflyor -> `Birinchi audioimni yozaman` -> ovoz yozish + alohida profil yozuvi -> Notiqlik kursini avtomatik OCHISH, majburiy davom emas
Suflyor -> `Shunchaki Suflyordan foydalanaman` -> faqat suflyor, kursga majburiy bog‘lash yo‘q

## Kirish tartibi
1. `01_DARSLAR/01_...md` ... `05_...md` — batafsil har bir dars.
2. `02_KONTENT_JSON/` — machine-readable o‘quv kontenti, mashqlar.
3. `03_SUFLYOR_EKOTIZIM/` — Suflyor rejimlari, audio va 30 kunlik sikl.
4. `04_DIZAYN_VA_ASSETLAR/manifest.json` — faqat oltita haqiqiy rasm, SHA256.
5. `05_INTEGRATSIYA/` — ekran, state, local data, navigatsiya, notif va tests.
6. `06_SINOV_VA_TAHRIR/` — tekshirishlar, bahsli o‘rinlar.

## Qat'iy cheklovlar
- Rasm chizma/grafika qo‘shma; faqat paketdagi oltita asl PNG. Ularni edit/crop/recompress qilma.
- Birinchi dars video: https://youtu.be/LkTNu_aWsMc (foydalanuvchi taqdim etgan, mavjudligini bu paket ishlab chiqishda tekshirmaganmiz).
- 3-darsdagi 17 mashqni qisqartirmay integratsiya qil; xom matnni alohida saqladik.
- Interaktiv mashqlar ovoz aniqligini AI bilan avtomatik baholashi shart emas va yangi internet xizmati kerak emas.
- Foydalanuvchi hal qilmagan parametrlarni `06_SINOV_VA_TAHRIR/ochiq_qarorlar.md` dagidek saqla, o‘zingcha taxminni yakuniy qaror deb ko‘rsatma.
- Xavfli/tibbiy asossiz da'volarni avtomatik foydalanuvchi ko‘radigan tasdiqlangan tavsiyalarga aylantirma.
