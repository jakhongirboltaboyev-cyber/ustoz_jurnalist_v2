# Bosh sahifa lentasi — 2026-11-04

## Amalga oshirilgan o‘zgarishlar

Branch: `feat/home-feed-promo-20261104`. Baseline: `44e0153b56bc57f09cb3e7173472b2908d906c03`.

Asl ZIP: `Ustoz_Jurnalist_SVAYP_PROMO_KUNLIK_TEST_CV_CODEX_TO_LIQ.zip`. 36 fayl, manifestdagi 35 hash va CRC tekshirildi. Asl promo 1672×941 piksel, SHA-256 bo‘yicha aynan saqlandi. `BoxFit.contain`, oq letterbox, butun karta bosiladi va accessibility nomi bor. O‘nta surat va ularning savol/variant/javoblari oldingi paket bilan bir xil; yangi portret nusxalari qo‘shilmadi.

Bosh sahifada bitta `HomeLearningFeed` ishlaydi. Vertikal `PageView.builder`, snap va .82 viewport peek saqlandi. Ketma-ketlik: promo → kunlik test → CV → bugungi jurnalist → haqiqiy darslar va tekshirilgan mashqlar. Hozir 30 karta: 4 asosiy, 18 dars kirishi, 8 manbali mashq kirishi. Virtual builder faqat kerakli sahifalarni quradi; jurnalistlarning boshqa kunlardagi suratlari lentada yo‘q.

Promo → mavjud `CoursePage(course-applicant)`. CV → mavjud `CvPage`. Kunlik test → mavjud `DailyTestPage`, o‘sha 5 savol, hisoblash, birlamchi kunlik natija va tarix. Quyidagi takroriy outlined `CV yaratish` tugmasi olib tashlandi; yuqoridagi CV shortcut va lentadagi CV kartasi qoldi. Fake News tugmasi saqlandi. Qabul ballari qo‘llanmasi promo bilan birlashtirilmadi: uning alohida vazifasi va mavjud tekshiruvlari saqlandi.

## Kontent va avtomatik discovery

- Besh amaldagi mini-dars va 5 savol: `lib/domain/ecosystem.dart`.
- `Jurnalistika nima?`: amaldagi modeldagi 4 `lessonDecisions` savoli va o‘sha mavjud sahifa.
- Besh Notiqlik darsi: amaldagi `assets/notiqlik/kurs_manifest.json`; mavjud Notiqlik route ochiladi.
- Esse va suhbat: `AdmissionContent.load()` orqali mavjud olti track o‘qiladi. Ularning fayllari, matni, dizayni, state va ichki navigatsiyasi o‘zgarmadi. Esse 2 va suhbat 3 dagi obyektiv savollar hisobga olinadi. `preferred_index` uslubiy tavsiyasi to‘g‘ri/noto‘g‘ri testga aylantirilmadi.
- 40 savol mavjud `suhbat_bank` manbasiga `open_response` sifatida ulandi; variant va avtomatik ball yo‘q. Kirish mavjud interview-track va uning birinchi darsni bajarish sharti orqali. Yangi nusxa yoki sun’iy savol yaratilmagan.
- Har bir savolda `questionId`, `lessonId`, `sourceRef`, `type` mavjud. Source ref haqiqiy manbadan adapter tomonidan hosil qilinadi. Hozir 11 obyektiv savol va 40 ochiq savol mavjud. Kunlik 5 savolning butun banki faol darslarga mos kelmasa, uning tugmasi faollashmaydi; eski scoring aralashtirilmadi.

Kelgusidagi alohida nashr qilingan darslar uchun `assets/home_feed/published_lessons.json` registri bor; hozir bo‘sh, soxta dars yo‘q. Yangi darsni shu katalogdagi haqiqiy JSON asseti bilan registrga kiriting: `id`, `asset`, `active:true`, `published:true`. Manba JSON: `id`, `title`, `body`, ixtiyoriy `questions` (`id`, `type`, `question`, `options`, `correct_index`). Manba ID mos bo‘lishi kerak. `sourceRef` avtomatik hosil qilinadi. Manba yo‘q/buzilgan yoki draft bo‘lsa karta yo‘q; savol yaroqsiz bo‘lsa quiz yo‘q, haqiqiy dars kirishi qoladi. `PublishedFeedLessonPage` matn va mavjud obyektiv savollarni o‘qiydi, javoblarni akkauntga ajratilgan lokal xotirada saqlaydi. CV bali yoki boshqa kurs completion berilmaydi. Boshqa kontent turi uchun manba adapteri kerak: internetdagi yoki Admin’dagi har qanday yozuv avtomatik darsga aylantirilmaydi.

## Kalendar va xotira

`journalists.json` — kengaytiriladigan registr; ID whitelist va 10 element chegarasi yangi lentada yo‘q. 11-jurnalist registr+asset orqali ishlashi sinovdan o‘tdi (fixture production kontentiga qo‘shilmadi). Har mahalliy kalendar kunda bitta tayinlov. Yarim tunda timer va resume yangilaydi. Sana/TZ orqaga qaytsa, oxirgi kuzatilgan kun saqlanadi; oldingi kunga yangi karta yaratilmaydi. Uzoq tanaffusda faqat tashrif qilingan kun uchun bitta yangi tayinlov. Yangi ko‘rilmagan jurnalistlar birinchi; ro‘yxat tugaganda tartibli takror, eski javoblar reset qilinmaydi va qayta ball berilmaydi. Bu lokal siyosat qurilma vaqtini ishonchli server vaqti deb e’lon qilmaydi.

Yangi scope: `<actor>-home-feed-v1`; eski `<actor>-daily-people-v1` faqat o‘qiladi. `version:1` eski envelope, answers/assignments/revealed/courseOpened va noma’lum maydonlar ko‘chirishda saqlanadi. Actor mos kelmasa yoki ma’lumot buzilsa, read-only holat va tushunarli xabar, asl faylga yozilmaydi. Yangi xotirada umumiy repository talab qiladigan `schemaVersion:1` ham bor. Haqiqiy Web sinovi MemoryRepository yashirgan shu format xatosini topdi; real FileRepository bilan regressiya testi qo‘shildi. Atomic write va oldingi snapshot zaxirasi mavjud repository orqali saqlanadi. Browser storage origin’ga bog‘liq; MacBookdagi boshqa origin progressi avtomatik Neon yoki Render’ga ko‘chirilgani da’vo qilinmaydi.

Yadroga faqat muvaffaqiyatli yozilgan yangi jurnalist javobi avvalgi stable event identity bilan uzatiladi. Dublikat javob va eski import uchun yangi hodisa berilmaydi. Yadro kodi o‘zgarmadi. Keyinchalik qo‘shiladigan yangi ID uchun yadro katalogida metadata bo‘lmasa, amaldagi yadro bunday hodisani xavfsiz rad etadi; lokal savol va saqlash ishlayveradi.

## Saqlash va tekshiruvlar

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/home_feed_20261104_133106/project.tar.gz`. 2476 fayl hash bilan qayta o‘qib tekshirildi; Git tarixi, maxfiy konfiguratsiyalar va avvalgi saqlanmagan fayllar xususiy zaxirada saqlandi. Build/kesh/venv tashlandi. Arxiv Git’dan tashqarida, 0600. 52 himoyalangan kurs/akkaunt fayli hash bo‘yicha o‘zgarmadi; avtomatik invariant testi bor. CV, backend, Neon, Google OAuth, bot va tunnel kod/config’iga diff yo‘q.

- `flutter analyze`: xatosiz.
- `flutter test`: **313 PASS**.
- `pytest backend/tests -q`: **146 PASS**, 1 upstream Starlette/httpx ogohlantirishi.
- Build yordamchi skriptlari: **11 PASS**.
- `flutter build web --release --no-web-resources-cdn`: PASS, alohida `/private/tmp/ustoz-home-feed-web` chiqishida. Amaldagi lokal serverning build katalogi o‘zgarmadi.
- `scripts/prepare_web_release.py`: PASS; bootstrap va xavfsiz worker tasdiqlandi. Eski `client.navigate()` orqali majburiy reload qaytmagan.
- 320/390/768 kenglik, 100%/200% matn: barcha 30 karta overflow’siz. Uzun sarlavhalar uchun o‘qiladigan scroll tuzatildi.
- Haqiqiy Chrome Web **390×844**: 11 assertion PASS. Touch svayp, promo→kurs, testni 5 savol bilan yakunlash→1/5, CV, jurnalistga javob, reload’dan keyin saqlanish tekshirildi. Bu alohida localhost va vaqtinchalik brauzer profilida, production foydalanuvchisi emas.
- 7 haqiqiy Web skrinshoti: `docs/screenshots/home_feed/`. Flutter widget render sinovi ham o‘tdi.

## Ochiq qolgan chegaralar

Android/iOS qurilma yoki emulyator ulanmagan; native qurilmada sinov bajarilgani aytilmaydi. Telegram Mini App ichidagi E2E va yangi release uchun GitHub CI/Docker build hali bajarilmagan. Lokal Docker mavjud emas. Yangi branch hali push/deploy qilinmagan.

Read-only Render tekshiruvi: mavjud xizmat Live `44e0153b56bc57f09cb3e7173472b2908d906c03`, Auto Deploy o‘chiq, branch `fix/platform-recovery-20261104_112405`, health check `/ready`. Production konfiguratsiya va bot o‘zgarmadi; Neon migratsiyasi bu frontend ishiga kerak emas.

Paket metadata’sida portretlar uchun `image_rights: Rights/permission to publish not confirmed; confirm before public release` va tarjimayi hol bo‘yicha `content_review` saqlangan. Suratlar ilgari ilovada mavjud bo‘lsa ham, ular uchun mustaqil litsenziya va hozirgi faoliyat haqidagi tashqi tekshiruv o‘tkazilgan deb ko‘rsatilmaydi. Yangi ommaviy release oldidan nashr huquqi va GitHub push/Render deploy tasdiqlanishi kerak. A15 production qabul mezoni hozir PENDING, yakunlangan deb e’lon qilinmaydi.
