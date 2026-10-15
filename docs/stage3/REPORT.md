# Ustoz jurnalist 2.0 — 3-bosqich hisoboti

## 1. Dastlabki audit

Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`. Eski loyihalar o‘zgartirilmadi. Boshlang‘ich holat toza, lokal Git mavjud. Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/ustoz_jurnalist_v2_2026-10-15_22-34-28_+05/project`. 791 fayl, 1 098 963 236 bayt; SHA-256 tekshiruvi mos. `.git` ham zaxirada, boshlang‘ich Git bundle mavjud. Audit tafsilotlari: `AUDIT.md`.

## 2. Tasdiqlangan dizayn bilan vizual moslik

**Demo sifatida ishlaydi; Android’da ko‘rilgan.** Original logo, original kapalak dekor va “Yana bir qadam.” saqlandi. Ikki PNG manba bilan baytma-bayt mos (`brand-verification.json`). Pastel uch xizmat kartasi va sariq/pushti/yashil gorizontal karusel Flutter widgetlaridir. To‘liq namuna rasmi fon qilinmagan. Moslashuv sabab masofalar va jurnalistik demo matnlar namunadan farq qiladi; piksel darajasida bir xil nusxa deb da’vo qilinmaydi. Profil fotosi o‘rnida lokal avatar, maktab testi o‘rnida jurnalistika savollari bor.

## 3. Yadro mexanizmi

**Ishlaydi va avtomatik testdan o‘tgan.** Bir userId bilan CV, shaxsiy profil, LEGO, test, dars, portfolio, yutuq va potensial reyting hodisalari bog‘landi. ID asosidagi mavzu→savol→mini dars→kurs aloqasi mavjud. Yadro lokal JSON formatida saqlanadi. Saqlash navbati, vaqtinchalik fayl, oldingi nusxa, xatoda ogohlantirish/retry va buzilgan fayl ustidan yozmaslik mavjud. Repository tiklash testi va Android fayli tekshirildi. Lokal saqlash shifrlanmagan; bu autentifikatsiya yoki server ishonchliligi o‘rnini bosmaydi.

## 4. Kunlik test va dars integratsiyasi

**Demo sifatida ishlaydi; avtomatik va Android sinovi bor.** 5 savol; barcha javoblar tugagach natija; har javob izohi; xato mavzudan bepul mini dars; darsni yakunlash; qayta sinov; rivojlanish tarixi. Android sinovi: birinchi variantlar tanlandi, 1/5 natija, mos dars ochildi va yakunlandi. Kuniga faqat bir asosiy urinish; qayta mashqlar ball hodisasini takrorlamaydi. Hozir faqat bitta 5 savolli to‘plam bor, yangi kunlarga yangi kontent generatori yo‘q. Fake News bitta sun’iy tekshirish simulyatsiyasidir; haqiqiy yangiliklar faktchekingi emas.

## 5. CV va PDF

**Eksport ishlaydi va testdan o‘tgan; saqlash/ko‘rish Android’da tekshirilgan.** Uch bosqichli forma, 10 maket, ma’lumotlarni saqlab shablon almashtirish, ixtiyoriy bo‘limlar. Klassik, Minimal, Zamonaviy, Ijodiy, Premium, Akademik, Korporativ, Portfolio, Elegant, Universal maketlarida sarlavha/tuzilma farqlari bor. Offline A4 PDF, tanlanadigan matn, sahifalash, Noto Sans OFL lotin/kirill. Uzun sun’iy matn bilan 10 PDF: jami 52 sahifa, A4 va Unicode tekshirildi; 52 sahifalik kontakt varag‘i vizual ko‘rildi. `pdf-validation.json`, `pdf-contact-sheet.png`. Android’da qo‘shimcha bir sahifali boshlang‘ich CV saqlandi va tizim ko‘rish oynasida ochildi (`pdf/android-export.pdf`). Bu bo‘sh qo‘shimcha bo‘limli demo foydalanuvchi, to‘ldirilgan haqiqiy CV emas. Android tizim ulashish oynasi PDF fayli bilan ochilgani tekshirildi (17-skrinshot); qabul qiluvchi tanlanmadi, hech kimga yuborilmadi.

## 6. LEGO profil

**Demo sifatida ishlaydi; avtomatik test va Android skrinshoti bor.** Bosh — ism, tana — qobiliyat, qo‘llar — bajariladigan ish, oyoqlar — qiziqishlar. Tahrirlanadi va shaxsiy holatda saqlanadi. Ism/CV va qobiliyat/ko‘nikma bog‘lanadi. Faqat egasining profilida ko‘rinadi; ommaviy DTOga kirmaydi. Profilni to‘ldirish ball bermaydi. Qurilmada barcha tahrir maydonlarining alohida kiritish sinovi bajarilmadi.

## 7. Reyting arxitekturasi va maxfiylik

**Model va maxfiylik testdan o‘tgan; TOP-5 demo; ball formulasi foydalanuvchi qarorini kutmoqda.** Maksimum 100 va daraja chegaralari uchun tuzilma mavjud. Tasdiqlangan vazn/formula yo‘q: real ball hisoblanmaydi. RatingEvent — manbasi va IDsi bor, takrorlanmaydigan potensial hodisa. Ochiq ko‘rinish dastlab o‘chiq. Ommaviy profil faqat nik/o‘rin/ball/daraja/tasdiq holatini oladi. Shaxsiy aloqa, CV, LEGO, xom javoblar berilmaydi. TOP-5 — aniq belgilangan sun’iy niklar. O‘z opt-in profili o‘rin hisoblanmaganini ko‘rsatadi. Nik formati va lokal namunalarga zidlik tekshiriladi; global yagonalik serversiz kafolatlanmaydi. Ommaviy server reytingi yo‘q.

## 8. Svayp tizimi

**Ishlaydi va widget testdan o‘tgan.** PageView: Kunlik test→Fake News→CV, indikatorlar va tegishli sahifani ochish. Besh asosiy bo‘lim va ichki qaytish yo‘llari sinovdan o‘tgan. Android’da asosiy bo‘limlar va Kunlik test→Fake News→CV svaypi ko‘rilgan. Fake News mexanizmi avtomatik darajada sinovdan o‘tgan; to‘liq Android simulyatsiya yo‘li alohida tasdiqlanmagan.

## 9. Server va ma’lumotlar bazasi

**Lokal baza ishlaydi; backend hali amalga oshirilmagan.** SchemaVersion 1, Application Support ichida `ecosystem-v1.json` va `.previous`. BackendGateway faqat kelajak shartnomasi; server, cloud bazasi, autentifikatsiya, to‘lov va AI ulanmagan. Hech qanday GitHub/Drive yuklash bo‘lmadi. Tahlilchi 497 so‘zli cheklangan offline imlo tekshiruviga tushirildi; noma’lum so‘zga avtomatik xato hukmi yo‘q. O‘girish 50 ekvivalent bilan eski lotin↔kirill; noma’lum/aralash tokenlar saqlanadi. To‘liq morfologiya/universal transliteratsiya/yangi taklif alifbosi interfeysga ulanmagan.

## 10. Avtomatik test natijalari va muhit

`flutter analyze`: **No issues found**. `flutter test`: **22/22 o‘tdi**. Loglar yonida saqlangan. Tekshiruvlar: model aloqalari, takroriy hodisa, tiklash, fayl buzilishi, maxfiy DTO, nik, daraja chegaralari, CVning 10 eksporti, navigatsiya, test→natija→dars→qayta sinov, LEGO maxfiyligi, til chegaralari. UI 320/390/768 va 320 uchun 1.3 matn masshtabida tekshirildi; bu barcha OS accessibility sozlamalari sinovi emas.

Flutter 3.47.2, Dart 3.13.2. Android API36 `emulator-5554` da debug yig‘ish va ishga tushirish muvaffaqiyatli; host grafika, Vulkan o‘chirilgan, DDS/Impeller o‘chirilgan ishga tushirish flaglari ishlatilgan. `cpuinfo_macos.cc:42` bu tekshiruvlarda takrorlanmadi. Flutter Intel Mac qo‘llab-quvvatlashi kelajakda tugashi haqida ogohlantiradi. Doctor Android litsenziya holatini noma’lum deydi; bu avtomatik tasdiqlanmadi. iOS: Xcode to‘liq emas, CocoaPods yo‘q — qurilma/iOS PDF ulashish va signing sinovi **bajarilmagan**. Release/App Store tayyorligi e’lon qilinmaydi. Sovuq emulyator startida kechikishlar kuzatilgan, unumdorlik benchmarki yo‘q.

## 11. Yaratilgan yoki o‘zgartirilgan fayllar

Yangi: `lib/domain/ecosystem.dart`, `lib/repositories/local_repository.dart`, `lib/features/home.dart`, `learning.dart`, `lego.dart`, `ranking.dart`, `cv_editor.dart`, `cv_pdf.dart`, `language_reference.dart`; original `assets/brand/`, PDF shriftlari/litsenziya; domain/navigatsiya/PDF testlari; `docs/stage3/` dalillar.

Moslashtirilgan: `lib/main.dart`, `lib/data/catalog.dart`, `lib/pages/courses.dart`, `tools.dart`, `media_profile.dart`, `pubspec.yaml`, `pubspec.lock`, `.gitignore`, `.gitattributes` (PDF binary), `test/widget_test.dart`, `README.md`. Paketlar: pdf, printing, path_provider. Keraksiz shared_preferences olib tashlandi; mavjud ilova ma’lumotlari/fayllari o‘chirilmagan.

## 12. Git commit identifikatorlari

Branch: `feature/ecosystem-stage3`. Boshlang‘ich: `34ac3ed817e5f7951117845535b7b92c21ed4e20`. Oraliq: `6ff19f0`. Yakuniy commit identifikatori chat yakuniy hisobotida beriladi (hujjat o‘z commit hashini oldindan o‘z ichiga ola olmaydi). Remote yo‘q, push bajarilmadi.

## 13. Haqiqiy skrinshotlar

`screenshots/` dagi fayllar adb orqali Android emulyatoridan olingan; maket emas. 01 bosh sahifa, 02 kurslar, 03 media, 04 hamjamiyat, 05 profil, 06 LEGO, 07 CV shablonlar, 08 PDF saqlash holati, 09 tizim PDF ko‘rish, 10 LEGO tahrirlar, 11 kunlik test, 12 natija, 13 bepul dars, 14 yakunlangan dars, 15 Fake News svaypi, 16 CV svaypi, 17 Android PDF ulashish oynasi. Widget rasmlari haqiqiy Android skrinshotlari deb hisoblanmagan. VS Code’ga aynan v2 uchun --new-window buyrug‘i muvaffaqiyatli yuborildi; ilova oynasining vizual holati alohida tasdiqlanmadi.

## 14. Bajarilmagan yoki qaror talab qiladigan ishlar

Haqiqiy reyting formulasi, server tekshiruvi, global nik, kontentning kunlik yangilanishi, to‘liq til mexanizmi va professional kontent muharriri keyingi kelishuvni kutadi. iOS to‘liq Xcode/CocoaPods va signing talab qiladi; tizim sozlamalari o‘zgartirilmadi. Android SDK litsenziyalarini foydalanuvchi o‘zi ko‘rib qabul qilishi kerak. iOS ulashish va real telefonda yakuniy sinov, keng accessibility/performance/release sinovlari qolgan. Backend, to‘lov, AI, follow/chat/like yangi funksiyalari qo‘shilmadi. Keyingi bosqich boshlanmaydi.
