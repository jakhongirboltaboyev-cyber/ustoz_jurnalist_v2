# CODEX — REPORTAJ 9 DARS VA KURSGA YO‘NALTIRUVCHI PARCHALAR

**Repo:** `/Users/macbookpro/Documents/ustoz_jurnalist_v2`. Yangi ilova yaratma. Antigravity'dan foydalanma. **Bu ZIP mavjud ilovaga integratsiya qilish uchun.**

## Vazifa va chegara
1. Git holatini o‘qi; zaxira branch/commit yarat (tarixni qayta yozma). ZIP materiallarini to‘liq audit qil.
2. Mavjud «Reportaj» yo‘nalishi / kursi / darslar manbasini top. Shu mavjud joyga 9 darsni tartibi bilan integratsiya qil. Parallel yangi kurs yoki eski «Abituriyent jurnalist» duplikatini yaratma. Dars 1–9 va bitta kurs bo‘lsin.
3. Darslar **maqola**. Ularni viktorina, o‘yin, majburiy testga o‘zgartirma. 1-darsdagi Doniyor surati va https://youtu.be/NKJk3tCVvUs videosi, 5-darsdagi https://youtu.be/UryulxsS1po videosi, 6-darsdagi sinopsis rasmini ko‘rsat. Mavjud video/embed komponenti bo‘lsa ishlat, Telegram WebView'da xavfsiz fallback havola ber; tashqi Youtube kontentni yuklab olib paketga solma.
4. 8 va 9-dars qisqa kontent: foydalanuvchidan kelmagan batafsil maqolani to‘qima; berilgan qisqa mazmunni ko‘rsat. Avvalgi qo‘shimcha kontent mavjud bo‘lsa muallif tasdiqlaganini tekshir, avtomatik ustiga yozma.
5. **Ekotizim orqali kursga tortish:** `feed_snippets.json` manbasidagi 9 qisqa parcha katalogini mavjud dars kartasi, vertikal svayp yoki tegishli tavsiya/«parcha» yuzalarida mavjud feed arxitekturasiga mos ulang. Barcha parchalarda `Reportaj darsiga o‘tish` CTA aynan mavjud Reportaj kursining tegishli darsini ochsin; deep-link ishlamasa mavjud kurs sahifasini ochsin. Joriy navigatsiya kodidagi route'larni o‘zing aniqlagin, ZIPdagi placeholder'ni production URL deb qabul qilma.
6. **Avtomatik kengayish:** yangi Reportaj darsi qo‘shilganda mavjud dars registridan keladigan fragment avtomatik paydo bo‘la olsin. Ammo bir darsdan ko‘pi bilan bitta kartochka va mavjud feedda haddan tashqari ko‘p reklama bo‘lmasin; ko‘rsatishni mavjud feed qoidalari va progressga moslashtir. Bu 9 parchani har kuni barchasini birvarakayiga chiqarish talabi emas.
7. Mavjud asosiy feeddagi promo, kunlik test, CV va 10 kunlik jurnalist kartalarini aynan saqla. Reportaj kursining parchasi ularga qo‘shimcha bo‘lsin, ichki darslar o‘zgarmasin. Abituriyent, Esse/Suhbat, 40 savol, Account/Admin, O‘girish va boshqa bo‘limlarga tegma.
8. Kontent aloqasi: parcha -> kurs/dars -> maqola, ortga qaytish -> parcha joyi. Foydalanuvchi o‘qigan dars progressi mavjud mexanizm bilan saqlansin; ma’lumotlar o‘chirilmasin.
9. A11y/responsiv: mobil Telegram Mini App kichik ekran, Android/iOS/web, rasmlar aspect ratio, matn, media, back nav. Darslar assets/manifest to‘liq buildga kirganini tekshir.
10. `flutter analyze`, `flutter test`, `flutter build web --release`, backend zaruratiga ko‘ra `pytest backend/tests`. Maxsus testlar: 9 dars tartibi, media yuklanishi, video URLlar, snippet CTA, ortga qaytish, eski foydali feed saqlanishi.
11. GitHub/Render release faqat yuqoridagi sinovlardan keyin; haqiqiy Render branch va live commitni aniqlagin. Backend/Neon migratsiya qilma. Renderga deploy vakolati yo‘q bo‘lsa, qo‘lda deploy uchun aniq qadamni ayt. Jonli Telegram UX tasdiqlanmagan bo‘lsa ochiq ko‘rsat.
12. Report: o‘zgargan fayllar, 9 darsning joylashuvi, media, 9 fragmentdan qaysi yuzalar chiqishi, test va ekran dalillari, Git commit va jonli versiya. «Fayl serverdan 200»ni «Telegramda ishladi» deb ko‘rsatma.

## Rad etiladigan xatolar
- Eski Reportaj/Abituriyent darslarini yo‘qotish.
- 9 maqolani kunlik testga aylantirish.
- 1-dars Doniyor rasmi yoki 6-dars sinopsis rasmini tashlab ketish.
- CTA hech qayerga olib bormasligi.
- «Reportaj»ning ikki yoki ko‘p nusxasi paydo bo‘lishi.
- Git reset --hard, force push, Neon data deletion, yashirin demo matni.
