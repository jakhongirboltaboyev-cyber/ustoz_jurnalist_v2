# Abituriyent jurnalist — vertikal svayp integratsiyasi

Branch: `feat/abituriyent-vertical-swipe-20261102`. Natija lokal ishlanma; GitHub push, serverga deploy va production chiqarish bajarilmadi. Android integratsiya testi tasdiqlanmagani sabab topshiriqning to‘liq qabul mezoni hali bajarilmagan.

## Saqlash va manba

Ishdan oldingi fayllar, oldingi til yadrosi bo‘yicha barcha lokal o‘zgarishlar va Git tarixi lokal zaxiraga olindi. Fayllar arxivdan qayta o‘qilib SHA-256 orqali asl nusxa bilan solishtirildi.
Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/admission_swipe_20261102_114354/before.tar.gz`.
Bu maxfiy lokal zaxira, Gitga kiritilmaydi. build/.dart_tool/.venv kabi qayta yaratiladigan kataloglar chiqarib tashlangan.
ZIP CRC o‘tdi, SHA256 manifestdagi 33 yozuv mos. 10 original surat byte-for-byte saqlandi. Dalillar: `source-audit.json`.

## Eski svayp tozalandi

`lib/features/home.dart` ichidagi gorizontal PageController, current indeksi, PageView, uchta eski hero-karta, indikatorlar, _hero yordamchi widgeti va chizilgan daftar tasviri olib tashlandi. Ular yangi lenta bilan parallel ishlamaydi. Eski gorizontal kartalarga oid testlar yangi navigatsiyaga moslashtirildi.
Fake News va CV umumiy funksiyalari o‘chirilmagan: bosh sahifada alohida tugmalar saqlandi. DailyTestPage/daily-v1 yo‘li boshqa yadro va bepul dars funksiyalarida ishlatilgani uchun saqlandi; eski svaypga ulangan kirish olib tashlandi. Umumiy kodni noto‘g‘ri o‘chirish amalga oshirilmadi.
Kurslar ro‘yxatidagi alohida takroriy «Abituriyent — Esse va suhbat» kartasi olib tashlandi. Mavjud «Abituriyent jurnalist» kursining Darslar → Esse/Suhbat yo‘llari haqiqiy kontentga ulandi.

## Yangi arxitektura va kunlik qoida

`daily.dart`: original JSON modeli va lokal saqlashga ega DailyPeopleController. Har profilning hash kaliti va content versiyasi bo‘yicha barqaror tartib, mahalliy kalendar kuniga bitta saqlanadigan topshiriq. Javobsiz karta keyingi kunga ko‘chadi. Bir kunning ikkinchi javobi o‘zgartirilmaydi. Parallel bosishlar ketma-ket saqlanadi; muvaffaqiyatsiz yozuv javobni ochmaydi. Bajarilgan karta tarix sifatida ko‘rinadi, yangi vazifa sifatida takrorlanmaydi. 10 karta tugagach yangi savollar to‘qilmaydi.
Qurilmada vaqt orqaga o‘zgarsa yangi topshiriq yaratilmaydi. Oldinga soxtalashtirilgan vaqt va boshqa qurilmadagi guest xotirasini offline tizim ishonchli nazorat qila olmaydi. Server sinxronizatsiyasi qo‘shilmadi.
Kun resume/reload va «Bugungi kartani yangilash» bosilganda yangilanadi; background timer yoki server kerak emas.
`daily_feed.dart`: vertikal PageView, viewportFraction=.8, snapping, oldingi/keyingi kartalarning bir qismi ko‘rinadi. Surat/header ustida svayp, uzun savol va izohlar uchun alohida ichki skroll. Javob berilmaguncha yechim/izoh/batafsil/CTA yashirin. Javob → izoh → batafsil → mavjud kursga o‘tish ketma-ketligi ishlaydi.
10 original surat: `assets/admission/swipe/01_assets/journalists/`. Hech biri generatsiya bilan almashtirilmagan.
Lokal progress guest va akkaunt bo‘yicha ajratilgan, oldingi admission progress fayli ustiga yozilmaydigan yangi `-daily-people-v1` scope ishlatiladi. Buzilgan xotira read-only qoladi.

## Esse va Suhbat

Mavjud AdmissionContent, AdmissionController, AdmissionHost/AdmissionCourse va JourneyController ishlatilgan. Yangi kurs IDsi yoki parallel kurs registratsiyasi yaratilmagan. Bosh sahifa CTA aynan mavjud CoursePage(course-applicant) ochadi; unda Darslar → Esse/Suhbat mavjud.
Esse: 3 dars (o‘z fikrini topish; esse xatolari; uslubiy xatolar). Suhbat: 3 dars (hayajon; ishonchli javob; bilmagan savolga halol javob). Paketdagi interaktiv mashqlar, tanlov izohlari, qayta yozish maydonlari va bosqichlar qo‘shildi. Subyektiv matnlarga avtomatik to‘g‘ri/noto‘g‘ri yoki imtihon bali berilmaydi.
Birinchi dars muallif matni tahrirsiz ilovada saqlangan, pedagogik izoh va misollar ajratilgan. Yakunlash uchun saqlangan matn, 4 refleksiya va explicit tugma kerak. Qolgan yangi darslarda tegishli mashqlar, qoralama, 3 o‘zini tekshirish mezoni va explicit yakunlash talab qilinadi. Faqat ochish completion emas.
Oldingi 12 dars va eski esse_nima unlock holati saqlanadi. Bepul tanishtiruvni yangi yoki oldingi yo‘ldan yakunlash davom etish imkonini beradi. To‘lov imitatsiyasi yo‘q.
40 savol bevosita yangi ZIP assetidan yuklanadi. Ularning IDlari, matni va metama’lumoti eski 40 savolga to‘liq mosligi tekshirildi; eski suhbat qoralamalari saqlanadi. Matnli javoblar va progress qayta yuklanadi. Ovoz ixtiyoriy: mavjud VoiceRecorder orqali har profil va mashq uchun alohida lokal katalog. Ruxsat faqat yozish bosilganda; mavjud 10 daqiqalik limit va haqiqiy OGG/Opus yoki M4A tanlash ishlatiladi. Audio server yoki Journey tarixiga yuborilmaydi. Brauzerda matnli javob ishlaydi, native audio mavjud emasligi ochiq ko‘rsatiladi.

## Yadro va video

Hodisalar: daily_quiz_answered, daily_profile_revealed, abituriyent_course_opened, essay_draft_saved, essay_practice_completed, interview_practice_completed, admission_lesson_completed. Kunlik javob va batafsil hodisalari stable identity bilan deduplikatsiya qilinadi. Person yozuvlari event metama’lumoti bo‘lib, avtomatik mustaqil kurs tavsiyasiga qo‘shilmaydi. Esse matni, savolga shaxsiy javob va audio tarix payloadiga kiritilmaydi. Oldingi yadro IDlari saqlangan.
Ikkita video mavjud videolar tizimi orqali Esse/Suhbat sahifalarida ham ko‘rinadi: `https://youtu.be/hd0lVS_tsH8`, `https://youtu.be/KCqY1w_e_6w`. Havola formati va offline/xato holatlari testlangan. Remote so‘rov cache miss bo‘lgani sabab videolarning hozir ommaga ochiqligi tasdiqlanmadi. Avtomatik yuklash yo‘q.

## Sinov va cheklovlar

Aniq natijalar: `test-results.json`. Analyzer xatosiz; barcha 291 Flutter testi o‘tdi (oldingi lokal til yadrosi testlari ham kiradi). Yangi modul uchun 10 unit/widget/vizual test: bir martalik javob, saqlash xatosi, restart, kun almashishi/rollback, kontent tugashi, haqiqiy vertikal gesture/snap, peek, kichik ekran/katta shrift, kurs navigatsiyasi, 6 dars progressi va eski qoralamani saqlash tekshirildi. Web release build va oddiy main Android debug APK build o‘tdi; Web output vaqtinchalik katalogda, eski server buildi almashtirilmadi. Aynan commitga tanlangan nusxa ham alohida katalogda pub get --enforce-lockfile, analyzer va 287 testdan muvaffaqiyatli o‘tdi; oldingi 4 ta lokal til yadrosi testi bu nusxaga kirmaydi.
Android integratsiya testi ikki marta urinildi: birinchi bajarilish yakunlanmadi, ikkinchida ADB package service `Broken pipe (32)` bilan ilovani ishga tushira olmadi. Bu sinov o‘tgan emas. Alohida test AVD ishlatilib, faqat shu test emulyatori to‘xtatildi; mavjud server/bot/tunnel to‘xtatilmadi. Sog‘lom Android qurilmada integratsiya va real mikrofon sinovi zarur. iOS to‘liq Xcode yo‘qligi sabab sinalmadi.
`widget_previews/` rasmlari haqiqiy Flutter widget rendereridan olingan, Android qurilma skrinshoti emas. Vizual ko‘zdan kechirish bajarildi.
Paket surat huquqlari va kasbiy tavsiflari ommaviy nashr uchun tasdiqlanmaganini o‘zi qayd etadi. AI namunaviy essening to‘liq muallif matni paketda yo‘q; faqat reja ko‘rsatilgan, to‘liq esse to‘qilmadi. Shu sabab ommaviy release/deploy qilinmadi.

## O‘zgargan fayllar

- lib/features/home.dart — eski karusel o‘rniga vertikal feed, umumiy Fake News/CV kirishi.
- lib/pages/courses.dart — mavjud kursning ikkita yo‘nalishi, takroriy katalog kartasini olib tashlash.
- lib/features/admission/{daily.dart,daily_feed.dart} — kartalar/kunlik xotira/widget.
- lib/features/admission/{model.dart,controller.dart,page.dart,tracks.dart} — source kontent, qoralama/mashq/finish va legacy moslik.
- lib/features/admission/{voice.dart,voice_store.dart,voice_store_native.dart,voice_store_web.dart} — ixtiyoriy, mashqqa ajratilgan lokal audio.
- lib/core/journey/{catalog.dart,planner.dart,ui.dart} — typed hodisalar, real kursga yo‘naltirish va unlock mosligi.
- assets/admission/swipe/** va pubspec.yaml — original kontent/suratlar asset registratsiyasi.
- test/{admission_swipe_test.dart,admission_track_widgets_test.dart,admission_swipe_visual_test.dart,ecosystem_navigation_test.dart,workshop_navigation_test.dart}.
- integration_test/admission_swipe_device_test.dart — mavjud, lekin device pass tasdiqlanmagan test.
- docs/admission_swipe/** — audit, hisobot va vizual dalillar.

Oldingi til yadrosi, .gitignore, Dockerfile, analysis_options, tools.dart va pubspec.lock bo‘yicha avvaldan qolgan o‘zgarishlar ushbu commitga aralashtirilmaydi. Account, CV, Notiqlik, Suflyor, Tahlilchi/O‘girish funksiyalariga yangi kod o‘zgarishi kiritilmagan. Backend, env, Neon, Render va bot sozlamalari o‘zgartirilmadi.
