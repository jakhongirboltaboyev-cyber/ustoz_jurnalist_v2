# Ustoz jurnalist 2.0

Flutter Android/iOS ilovasi. Shior: **Yana bir qadam.** Jurnalistika kontenti va TOP-5 — DEMO.

## Ishga tushirish va tekshirish

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d <device-id>
```

Ushbu Intel Mac’da API 36 Android emulyatorida tekshirilgan ishga tushirish:

```sh
flutter run -d emulator-5554 --disable-dds --no-enable-impeller
```

Emulyator host grafikasi va Vulkan o‘chirilgan holda ishlatilgan. Bu ilovaning doimiy talabi emas. iOS qurilmada sinash uchun to‘liq Xcode, CocoaPods va signing muhiti kerak.

## Tuzilma

- `lib/domain/ecosystem.dart`: foydalanuvchi, CV, LEGO, test, rivojlanish, yutuq va reyting modellari; ID bilan bog‘langan 5 savol/5 mini dars.
- `lib/repositories/local_repository.dart`: versiyali lokal JSON, vaqtinchalik fayl orqali atomik almashtirish va oldingi nusxa; kelajak backend interfeysi.
- `lib/data/catalog.dart`: yagona holat, doimiy saqlash navbati, kundagi asosiy urinish va takroriy mashqlarni ajratish.
- `lib/features/`: original brendli bosh sahifa, PageView, test/dars/natija, CV/PDF, shaxsiy LEGO, reyting va cheklangan til xizmatlari.
- `lib/pages/`: kurslar, media, hamjamiyat, shaxsiy profil.
- `assets/brand/`: foydalanuvchi bergan o‘zgartirilmagan logo va kapalaklar.
- `assets/fonts/pdf/`: PDF uchun OFL Noto Sans lotin/kirill shriftlari.
- `docs/stage3/`: audit, tekshiruv loglari, PDF QA va Android skrinshotlari.

## Saqlash va maxfiylik

Yadro ma’lumotlari qurilmaning Application Support katalogidagi `ecosystem-v1.json` da saqlanadi. Oldingi holat `.previous` nusxada qoladi. Buzilgan yoki mos kelmaydigan fayl avtomatik ustidan yozilmaydi; ilova ogohlantirish bilan o‘qish rejimiga o‘tadi. Ma’lumotlar shifrlanmagan lokal ilova fayli; qurilma yoki zaxira nusxasi himoyasini almashtirmaydi.

Testlar, mini darslar, CV, LEGO, nik/ko‘rinish sozlamalari, saqlangan materiallar doimiy holatga kiradi. Hamjamiyatning oldingi demo suhbatlari serverli chat emas.

CV 10 xil A4 PDF maketiga offline eksport qilinadi; matn tanlanadi, uzun matn bir necha sahifaga bo‘linadi. Qurilmaga saqlash, tizim PDF ko‘rish/chop oynasi va ulashish oynasi mavjud. Ulashish faqat foydalanuvchi tanlagan amal orqali bajariladi.

## Hozirgi chegaralar

Tasdiqlangan reyting formulasi yo‘q: haqiqiy ball berilmaydi. Potensial hodisalar takrorlanmas ID bilan saqlanadi. TOP-5 sun’iy namuna. Ommaviy DTO faqat nik, o‘rin, ball, daraja va tasdiq holatini oladi; shaxsiy CV/LEGO unga kirmaydi. Ko‘rinish dastlab o‘chiq. Global nik yagonaligi va natija ishonchliligi serversiz tasdiqlanmaydi.

Tahlilchi faqat 497 so‘zli boshlang‘ich imlo bazasiga tayanadi; noma’lum so‘z xato deb hukm qilinmaydi. O‘girish 50 tekshirilgan ekvivalent bilan eski lotin/kirill yo‘nalishida ishlaydi; noma’lum/aralash tokenni buzmay saqlaydi. To‘liq morfologiya, universal transliteratsiya va taklif etilgan yangi alifbo xizmati hali ulanmagan.

Backend, autentifikatsiya, haqiqiy to‘lov, AI va ommaviy reyting serveri ulanmagan. Hech narsa tashqi Git xizmatiga yuklanmagan.
