# Fake News — yangi SOLO o‘yini

Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Branch: `feature/fake-news-solo-replacement`.

## Natija

Bosh sahifadagi mavjud Fake News kartasi yagona yangi Flutter/Dart o‘yinini ochadi. WebView ishlatilmaydi. Bir o‘yin: rol → axborot tayyorlash/buzish → dalillar → tergov → sud → g‘alaba yoki mag‘lubiyat → qayta o‘ynash.

6 ishtirokchi: Siz va 5 lokal bot; 3 Muhbir, 2 Tahlilchi, 1 Troll. Boshqa ishtirokchilar roli natijagacha yopiq. Muhbir xabarni tasniflaydi; Tahlilchi ko‘proq dalil oladi; Troll vahima, soxta hujjat yoki janjal usulini qo‘llaydi. Usullar qo‘shimcha anonim gumon tarqalishiga, bir Muhbirning tekshiruv tanloviga yoki Troll dalilni yashirishiga ta’sir qiladi. 9 ta xayoliy vaziyat saqlangan.

Botlarga faqat o‘z roli, shaxsiy tekshiruvlar va ochiq e’lon qilingan dalillar beriladi. Ovoz berish funksiyasi boshqa rollar ro‘yxatini yoki ssenariyning yashirin haqiqatini olmaydi. Anonim gumon bilan imzolangan tahrir izi turlicha baholanadi. Bitta gumondor 6 ovozdan kamida 4 tasini olsa hukm chiqadi; tenglik yoki yetarli ko‘pchilik bo‘lmasa Troll qutuladi. Har o‘yin bitta to‘liq tergov–sud siklidir.

## Eski o‘yin va ma’lumotlar

Eski `FakeRound` o‘ynaladigan mexanikasi, eski ekran va unga tegishli sinov/JS parity fixture olib tashlandi. Faqat tarixiy v1 natijalarni o‘qish/tekshirish modeli qoldi; u alohida o‘yin yoki navigatsiya yo‘li emas. `FakeNewsPage` yagona mavjud kirish nuqtasi orqali yangi `FakeNewsScreen`ni ochadi. Bosh sahifa qayta yaratilmagan.

Yangi `soloSession` va `soloRecords` maydonlari mavjud lokal snapshotga qo‘shildi. Tugallanmagan o‘yin amallaridan tiklanadi; yakunlangan o‘yin, qarorlar, dalillar va vaqt saqlanadi. Yakuniy rol, ssenariy, ovoz, tekshiruvlar, xatolar va o‘yin ochkosi lokal tavsiya yadrosiga uzatiladi. CV reytingiga ball berilmaydi.

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/solo_replace_20261022_211727/project.tar.gz`. 919 fayl arxiv ichidan SHA-256 bilan solishtirilgan; `.git` ham kiritilgan. Build va `.dart_tool` qayta yaratiladigan kesh sifatida kiritilmagan. Androidning oldingi lokal snapshoti ham shu katalogda alohida saqlangan. 98 himoyalangan fayl o‘zgarishsiz: logo, kapalakli fon, bosh sahifa, kurslar, CV, LEGO va foydalanuvchining oldindan mavjud til ishlari. Umumiy `catalog.dart`da faqat o‘yin saqlash/yadro chegarasi o‘zgardi; `learning.dart`dagi bitta izoh yangilandi.

## Sinovlar

- `flutter analyze --no-pub`: muammo topilmadi.
- `flutter test --no-pub`: **107/107** o‘tdi.
- Uchala rol × 9 ssenariy, noqonuniy bosqich o‘tishlarini rad etish, yashirin rollarni ochmaslik, botlarning kuzatilgan dalillarga tayanishi, ko‘pchilik hukmi, g‘alaba/mag‘lubiyat, lokal tiklash va tarixiy ma’lumotlar mosligi tekshirildi.
- Widget sinovlari 320×568 kichik ekran va 1200×1600 katta ekranlarda, uchala rolni yakunlash, qayta o‘ynash va orqaga qaytish bilan o‘tdi. Mavjud CV, PDF, kurslar, tarjima, imlo va profil sinovlari ham o‘tdi.
- Android API 36 emulyatorida bosh sahifadan kirish, Muhbir, Tahlilchi va Troll bilan yakunlash, sud ovozlari, qayta o‘ynash, bosh sahifaga qaytish va beshta asosiy bo‘lim navigatsiyasi tekshirildi.
- Emulyator Wi-Fi va mobil interneti o‘chirilgan paytda o‘yinlar yakunlandi. Keyin ikkala sozlama avvalgi yoqilgan holatga qaytarildi. Server/API ishlatilmadi.
- Ilova majburan yopilib ochilganda sessiya qayta ochildi. Eski natijalar arxivda qoldi.
- Haqiqiy Android skrinshotlari `screenshots/`da. Ular Flutter maketi yoki generatsiya qilingan ekran emas.

## Asosiy fayllar

- `lib/features/fake_news/solo.dart`: yangi lokal o‘yin va bot qarorlari.
- `lib/features/fake_news/screen.dart`: barcha yangi o‘yin ekranlari.
- `lib/features/fake_news/engine.dart`: umumiy model va faqat tarixiy natijalarni o‘qish tekshiruvi; eski o‘ynaladigan engine yo‘q.
- `lib/data/catalog.dart`: lokal saqlash va yadro integratsiyasi.
- `assets/fake_news/`: foydalanuvchi bergan ZIP resurslari. Asl ilova logosi almashtirilmagan.
- `pubspec.yaml`: faqat yangi asset kataloglari qo‘shildi; oldingi yozuvlar saqlandi.
- `test/fake_news/solo_test.dart`, `storage_test.dart`, `widget_test.dart`: yangi mexanika, eski ma’lumot va navigatsiya sinovlari.
- `test/ecosystem_navigation_test.dart`: Fake News kirishi yangi ekran matniga moslashtirildi.

`asset-source.json` ZIP va resurslarning nazorat summalarini saqlaydi. `protected-files.json`, test loglari, `apk.json` va `android-validation.json` tekshiruv dalillaridir.

## Qolgan cheklovlar

iOS qurilmasida ishga tushirish tekshirilmadi: tizimda to‘liq Xcode o‘rniga Command Line Tools tanlangan. Android jismoniy telefonda sinov o‘tkazilmadi; APK debug turida. Botlar lokal qoidalarga asoslangan, tashqi AI emas. Balans keng foydalanuvchi sinovi bilan baholanmagan. PVP yoki server qo‘shilmadi.

Oldindan mavjud `language_reference.dart`, `tools.dart`, til ma’lumotlari va tegishli testlardagi foydalanuvchi o‘zgarishlari saqlandi hamda ushbu commitga qo‘shilmadi. `pubspec.yaml`ning indeksiga faqat yangi asset yozuvlari kiritildi.
