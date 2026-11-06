# CODEX — «MAQOLA» 8 DARSNI USTOZ JURNALIST V2 GA INTEGRATSIYA QILISH

Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`

## Vazifa

Ushbu paketdagi 8 ta darsni mavjud **«Maqola» yo‘nalishi**ga aynan tartibi bilan qo‘shing. Eski mavjud kursni dublikat qilmang. Dars 1 videoni ichida ko‘rsating (https://youtu.be/evM0RnNDhVY); dars 3 «Lid»ni 3-bosqichli o‘yinli interaktiv tajribaga aylantiring; qolgan darslarni maqola o‘qish sahifalari sifatida bering. Hamma bo‘limlar, reportaj kursi, Bosh sahifadagi svayp, Abituriyent, Account/Admin, Neon, CV va boshqa tayyor interfeyslarga tegmang.

## Kontent manbasi

- `darslar/01...08...md` — belgilangan dars matnlari.
- `03_lid_oyin.md` — o‘yinning o‘quv vaziyatlari, javoblari va tushuntirishlari. Ular yordamchi-generated mashqlar, muallifning original iqtibosi emas.
- Maqola 1 video: YouTube `evM0RnNDhVY`. Havola, xavfsiz embed yoki tashqi ochish rejimi joriy platformadagi imkoniyatga mos bo‘lsin; videoni yuklab olib ZIPga qo‘shmang.

## Xavfsiz integratsiya

1. Avval mavjud «Maqola» moduli/route, dars modeli va progress ma’lumotlarini inventarizatsiya qiling.
2. Barcha o‘zgarishlarni alohida Git branchda qiling; toza backup nuqtasi yarating. `reset --hard`/`push --force` taqiqlanadi.
3. Dars identifikatorlarini barqaror va noyob qiling; avvalgi progressni yo‘qotmang.
4. Kontentni Markdown sifatida ko‘rsatishda sarlavha/ro‘yxat va o‘zbek belgilarini to‘g‘ri chiqaring.
5. 3-dars o‘yinida tanlovlar ketma-ket ochilsin, tushuntirish va qayta urinib ko‘rish bo‘lsin; 2-dars Sarlavhani o‘yin bilan almashtirmang.
6. Boshqa funksiyalardagi vizual dizaynni o‘zgartirmang. Keraksiz refaktor qilmang.
7. Video va tashqi havolalar ishlashini, mobil/Telegram WebView'dagi fallbackni tekshiring.
8. `flutter analyze`, `flutter test`, `flutter build web --release`, `pytest backend/tests` ni ishga tushiring, 8 dars route va o‘yin bosqichlari uchun regressiya testlarini qo‘shing.
9. Agar deploy ruxsat etilgan bo‘lsa, to‘g‘ri Render branchini tekshirib deploy qiling va Live commitni isbotlang. Production bazada ruxsatsiz migratsiya qilmang.

## Qabul mezonlari

- 8 ta alohida dars, tartib 1–8, bitta «Maqola» kursi.
- 1-dars video mavjud va ishlaydi.
- 3-dars interaktiv, 2-dars oddiy maqola.
- Qolgan 7 ta dars maqola shaklida o‘qiladi.
- Hech bir boshqa yo‘nalish o‘zgarmaydi.
- Har bir darsda yuqoridagi asl mavzular va misollar bor.
- Test, build va real UI ko‘rish dalillari mavjud.
