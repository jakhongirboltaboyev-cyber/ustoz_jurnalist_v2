# Maqola — 8 dars integratsiyasi

2026-11-06. Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Boshlang‘ich commit: `8444929af4ac1385b96417453270f6e33e35155d`.
Branch: `feat/maqola-eight-lessons-20261106`.

## Zaxira va manba

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/maqola_20261106_162228/project.tar.gz`.
2703 fayl, `.git` va lokal konfiguratsiya ham saqlandi; qayta hosil qilinadigan build/SDK/venv keshlar kiritilmadi. Arxivdagi har bir fayl SHA-256 bilan qayta o‘qib tekshirildi. Zaxira Git’dan tashqarida, arxiv huquqi 0600.

Manba: foydalanuvchi yuborgan `Ustoz_Jurnalist_MAQOLA_8_DARS_YAKUNIY_CODEX.zip`.
12 fayl: README, 8 dars, 2 integratsiya ko‘rsatmasi va manifest. ZIP CRC va manifestdagi 11 SHA-256 yozuvi o‘tdi. Hammasi `assets/maqola/`ga baytma-bayt aynan nusxalandi. Litsenziya fayli taqdim etilmagan; paketdagi mualliflik/manba va tahririy qo‘shimchalar haqidagi izohlar saqlandi. Tashqi YouTube videosi yuklab olinmadi.

## Darslarning yagona yo‘li

`Kurslar → Jurnalistika — ilk qadam → Maqola yozish`.
Yangi parallel kurs yaratilmagan. Asosiy ro‘yxat aynan 8 dars:

1. Maqola nima? — Maqola yozish texnikasi (matn va video).
2. Sarlavha qo‘yishning uch usuli (maqola, o‘yin emas).
3. Lid — «Muharrir bo‘l!» (matn va 3 bosqichli interaktiv mashq).
4. Umumiy ma’lumotlar va manbalar bilan ishlash.
5. Xulosa yozish texnikasi.
6. Xabar yozish qoidalari.
7. Tanqidiy maqolalar.
8. Ijodiy maqola.

Avvalgi uch namunaviy mashg‘ulot shu moduldagi yig‘iluvchi bo‘limda saqlandi. Ularning eski ID/progressi o‘zgarmadi. «Oldingi/Keyingi dars», kursdan darsga kirish, orqaga qaytish va progress tarixidan darsga qaytish mavjud.

1-dars videosi: https://youtu.be/evM0RnNDhVY . Mavjud xavfsiz video komponenti va tashqi YouTube fallback ishlatiladi. Rasmiy oEmbed metadata so‘rovi HTTP 200 qaytardi. Offline va tashqi ochish xatolari uchun mavjud yordamchi testlandi. Bu haqiqiy Telegram ichida video tomosha qilib tekshirildi degani emas. Dars matnlari va o‘yin internetsiz; videoga internet kerak.

## Lid mashqi

27 tanlov kombinatsiyasi testlangan. Aynan ZIP’dagi uch vaziyat, uchta variant, kutilgan B/A/B tanlovi va izohlar typed registrga manbadan hosil qilinadi. Vaziyatlar muallifning asl iqtibosi emasligi haqidagi izoh o‘quvchiga saqlanadi.

Bosqichlar bittadan ko‘rinadi. Tanlovsiz keyingi bosqichga o‘tib bo‘lmaydi; bir bosqichda javobni takror bosib ball yig‘ib bo‘lmaydi. Har tanlovdan keyin manbadagi izoh, oxirida 0–3 / 3 natija va qayta urinish mavjud. «Kutilgan tanlov» ushbu mashq mezoni, umumiy jurnalistik mahoratning mutlaq bahosi emas. Natija CV reytingiga aylantirilmaydi.

Uchala bosqich va natija ko‘rilmaguncha 3-darsni yakunlash tugmasi faol emas. To‘g‘ri javoblar soni darsni tugatishni majburan cheklamaydi. Yakunlash faqat foydalanuvchi tugmasi bilan bo‘ladi. Qayta urinish yangi raund; avval saqlangan dars progressini o‘chirmaydi. Joriy raund tanlovlari sessiyada, yakunlangan dars progressi mavjud lokal saqlash mexanizmida saqlanadi; raundni yopib ochganda davom ettirish xotirasi bu bosqichda qo‘shilmadi.

## Yadro va saqlash

Barqaror ID: `maqola:<fayl-slug>`.
Mavjud CoreActivity/Journey va DemoState.complete/flush orqali boshlash/yakunlash hodisalari; maqola matni yadro tarixiga yozilmaydi. Sakkizta ID katalogda va haqiqiy navigatsiyada mavjud. Sahifani ochish yakunlash emas. Lokal yozish xatosida qayta saqlash mumkin. Read-only rejimda natija yozish tugmasi faol emas. Potensial rating hodisalari mavjud siyosatga ko‘ra points=null bo‘lib qoladi; CV ballari berilmadi.

Real vaqtinchalik faylga yozish/qayta tiklash testida eski Maqola va Reportaj progressi, yangi 8 dars, CV ma’lumotlari hamda dublikat yakunlashdan himoya tekshirildi.

## O‘zgargan fayllar

- `assets/maqola/`: ZIP’dagi 12 asl fayl.
- `lib/features/maqola/model.dart`, `registry.g.dart`, `page.dart`: 8 dars, source-backed Lid mexanikasi, ekranlar va Markdown ko‘rsatish.
- `scripts/generate_maqola_registry.py`: manifest/ssenariydan registr hosil qilish, `--check` bilan moslikni tekshirish.
- `lib/pages/courses.dart`: faqat Maqola moduliga kirish va kurs progressiga yangi ID’larni qo‘shish.
- `lib/core/content_catalog.dart`, `lib/core/journey/ui.dart`, `lib/features/core_step.dart`, `lib/features/learning.dart`: yangi darslar uchun mavjud yadro/progress yo‘llarini bog‘lash.
- `pubspec.yaml`: faqat 3 asset katalogi; yangi paket yo‘q.
- `test/maqola_test.dart`: 49 ta yangi unit/widget testi.
- `test/core/engine_test.dart`: mavjud navigatsiya katalogining ruxsat etilgan darslari qatoriga yangi ID’larni kiritish.
- `docs/home_feed/protected-course.sha256.json`: faqat courses.dart uchun yangi hash.
- `docs/maqola_20261106/`: hisobot, tekshiruvlar va skrinshotlar.

## Sinovlar va cheklovlar

- `flutter analyze`: No issues found.
- `flutter test`: **380 passed**, shu jumlada 49 Maqola testi.
- 320/768 px, 200% matnda 8 dars; 320 px / 200% matnda uch bosqich, izoh, yakunlash, 0/3 va 3/3 natija, qayta o‘ynash.
- `flutter build web --release --no-web-resources-cdn`: PASS; alohida `/private/tmp/ustoz-maqola-web`. Mavjud lokal server buildi almashtirilmadi.
- Mavjud xavfsiz Web worker/bootstrap tayyorlash tekshiruvi PASS.
- `pytest backend/tests`: **146 passed**, 1 mavjud Starlette/httpx deprecation ogohlantirishi.
- `flutter build apk --debug --target-platform android-x64 --no-pub`: PASS. APK ichidagi 12 source asset asl fayllarga teng.
- Web build ichidagi 12 source asset ham asl fayllarga teng.
- 102 himoyalangan Reportaj/Feed/Abituriyent/Account/Notiqlik/asset fayllari zaxira bilan hash bo‘yicha teng. Backend, Neon, bot, Google OAuth, CV/Suflyor va lokal server/tunnel o‘zgarmadi.
- Android qurilmada ishga tushirish bajarilmadi: ulangan qurilma yo‘q; avvalgi API 36 emulyatoridagi Android tizimi qulagan. APK yig‘ilishi qurilmada to‘liq sinov o‘rnini bosmaydi.
- iOS bajarilmadi: faqat CommandLineTools, to‘liq Xcode/simctl yo‘q.
- Haqiqiy brauzer/Telegram UI sinovi bajarilmadi: CUA browser access host unavailable. Cheklov boshqa boshqaruv texnologiyasi bilan aylanib o‘tilmadi.

`screenshots/390-*.png` va `1280-*.png` — haqiqiy Flutter renderer tasvirlari. Kursning boshi/oxiri, 1-dars/video, 2/4/7/8-darslar, Lidning 3 bosqichi/izohlari va natijasi. Production Telegram skrinshotlari deb ko‘rsatilmaydi. Bu tasvirlar izolyatsiyalangan test sahifalaridan; production akkaunt/natija yaratilmagan.

GitHub push va Render deploy bu lokal hisobot yaratilgan vaqtda bajarilmagan; jonli Mini App hali oldingi Reportaj release’da. Nashr uchun alohida tasdiq kerak, Neon migratsiyasi talab qilinmaydi.
