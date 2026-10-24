# 1-dars — Jurnalistika nima?

Muallif: **Jahongir Boltaboyev — Ustoz jurnalist**.

## Ilovadagi yo‘l

Bosh sahifa → Kurslar → Jurnalistika — ilk qadam → **1-dars. Jurnalistika nima?**.
Shu dars Jurnalistik darslar modulining boshidan ham ochiladi. Yangi alohida ilova yaratilmadi.

## Dars tarkibi

- Siz xabarda bergan kirish hikoyasi to‘liq saqlandi va ikki bobga ajratildi.
- Biriktirilgan 30 slaydning nutq izohlari asosida 9 bob: bitta surat, tasavvur/haqiqat, axborot tarixi, jurnalist kasbi, Richard Jewell, Pentagon hujjatlari, Uotergeyt, vazirga qaytish va xulosa.
- Yangi Ş/Ğ/Ö/Ç yozuviga moslashtirildi; original xorijiy nomlar saqlandi.
- Kabinet va tadbirning xayoliy AI tasvirlari taqdimotning o‘zidan olindi, sahnalashtirish deb belgilandi. PowerPoint fayli o‘zgartirilmadi; uning animatsiyalarini ijro etish emas, native Flutter dars interfeysi yaratildi.
- Video: https://www.youtube.com/watch?v=qjmt9NFW__0 . YouTube oEmbed ochiq metama’lumoti “Ustoz jurnalist birinchi dars”, kanal “Ustoz jurnalist - Zamonaviy media taʼlim dasturi” ekanini tasdiqladi. Butun video ko‘rib chiqilgani yoki transkript yuklangani da’vo qilinmaydi.
- Video tugmasi YouTube ilovasida yoki brauzerda ochadi. Internet kerak. Ochilmasa havolani nusxalash mavjud. Video ilovaga yuklab olinmadi va offline video deb ko‘rsatilmaydi.
- O‘qilgan boblar foydalanuvchining “O‘qib bo‘ldim” tugmasi bilan belgilanadi; video avtomatik ko‘rildi deb hisoblanmaydi.
- Matn va o‘yin offline. Boblar, tugallanmagan o‘yin va yakuniy urinishlar lokal saqlanadi.

## Dalil izidan — o‘yin

Barcha personaj va vaziyatlar xayoliy. 5 bosqich:

1. Surat nimani tasdiqlashi va nimani tasdiqlamasligini ajratish.
2. 5 manbadan 3 tasini tekshirish: asl surat, tadbir dasturi, tomonlarning izohi, izohlar yoki anonim qayta ulashish.
3. Dalilga mos, ortiqcha oqlov yoki ayblovsiz xulosa tanlash.
4. Tekshirilgan faktga mos sarlavha tanlash.
5. Oldingi xabarni ochiq va manbali tuzatish.

Har qarordan keyin izoh beriladi. Natija 0–100 oralig‘idagi **mashq bali**; CV/umumiy reyting bali emas. To‘rtta qaror ×20 va manba tanlash 20 ballgacha. Kamida uch manba ochilgani uchun amalda eng past yo‘l 7 ball olishi mumkin. Natija, qayta o‘ynash va darsga qaytish mavjud. Chiqilganda o‘yin keyin davom etadi.

Dars yakuni uchun 9 bob o‘qilgan deb belgilanishi va bir o‘yin tugashi kerak. Bu proktorlangan imtihon yoki video ko‘rilganligining texnik tasdig‘i emas. Yadroga faqat dars/praktika hodisalari va mavzular bo‘yicha to‘g‘ri/noto‘g‘ri natijalar uzatiladi; matn, tashqi yozishma yoki AI tahlili yo‘q.

## Saqlash va moslik

Yangi journalismLessonOne maydoni eski snapshot uchun ixtiyoriy. Eski profil, CV, kurslar va Fake News yozuvlari saqlanadi. Buzilgan yangi dars yozuvi asosiy profilni bloklamasdan alohida quarantine maydonida saqlanadi. Qayta yakunlash bir xil urinish yoki dars natijasini takrorlamaydi. Saqlash xatosi ochiq ko‘rsatiladi, qayta urinish bor.

## Manbalar

Asl taqdimot: /Users/macbookpro/Downloads/Ustoz_Jurnalist_1_Dars_Animatsion.pptx. Xesh va slaydlar soni lesson_materials/journalism_one/manifest.json da. Asl intro va nutq izohlari shu katalogda. tool/build_first_lesson.dart boblarni qayta hosil qiladi.

Tarixiy ma’lumotlar uchun taqdimot izohlaridagi manbalar va tekshirilgan rasmiy sahifalar ilovadagi “Manbalar va muallif haqida”da bor:

- https://www.loc.gov/exhibits/bibles/the-gutenberg-bible.html
- https://www.pulitzer.org/page/biography-joseph-pulitzer
- https://www.fbi.gov/history/field-office-histories/atlanta
- https://www.archives.gov/research/pentagon-papers
- https://www.fbi.gov/history/cases-and-criminals/watergate
- https://www.archives.gov/education/lessons/watergate-constitution/chronology.html

Video ochish uchun rasmiy Flutter url_launcher paketi qo‘shildi. Boshqa backend, to‘lov yoki AI API qo‘shilmadi.

## Tekshiruvlar

- flutter analyze: xatosiz.
- flutter test: **155/155**. 12 yangi dars sinovi: o‘yin, ball, noqonuniy holatlarni rad qilish, 30 slayd/9 bob mosligi, eski ma’lumot, davom ettirish, takroriy natijani oldini olish, kurs/modul va tavsiya navigatsiyasi, YouTube URL/fallback, boblarni o‘qish, yakunlash, qayta o‘ynash va katta shriftli 320px ekran.
- Android debug APK yig‘ildi. Qurilmadagi amaliy tekshiruvlar validation.json da alohida qayd etiladi.
- iOS qurilma sinovi bajarilmadi: to‘liq Xcode muhiti mavjud emas. Kod va link ochish paketi Android/iOS uchun mos.

Zaxira: /Users/macbookpro/Documents/ustoz_jurnalist_backups/lesson_one_start_20261024_154548/project.tar.gz.
Tasdiqlangan oldingi holat a64bf19 va confirmed-working-20261024_152012 belgisi saqlangan.

Android amaliy tekshiruv: samolyot rejimida to‘liq raund o‘ynaldi, 100/100 mashq bali olindi. Birinchi dalil tanlangandan keyin ilova yopilib qayta ochildi: o‘sha bosqich va dalil saqlandi. Natijadan qayta o‘ynash yangi identifikator bilan 1/5 bosqichga qaytdi; oldingi urinish saqlandi. Darsga qaytish tekshirildi. Sinovdan so‘ng samolyot rejimi avvalgi o‘chiq holatiga qaytarildi. Eski 14 ta ma’lumot bo‘limi to‘liq raunddan keyin ham o‘zgarmadi. Skrinshotlar screenshots katalogida; APK manzili va SHA-256 validation.json da.
