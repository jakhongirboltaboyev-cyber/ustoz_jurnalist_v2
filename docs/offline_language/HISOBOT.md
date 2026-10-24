# Offline o‘zbek tili xizmatlari — 24.10.2026

Tahlilchi va O‘girish mavjud ilova ichida yangilandi. Backend, server yoki AI API qo‘shilmadi. Foydalanuvchi ma’lumotlari tozalanmadi.

## Natija

- O‘girish bosh sahifada Tahlilchi bilan teng, mustaqil karta.
- Uch yo‘nalish: kirill → yangi lotin (Ş/Ğ/Ö/Ç); eski yoki yangi lotin → kirill; lotin → yangi lotin.
- O‘girish imlo lug‘ati yuklanishiga bog‘liq emas. URL, email, kod, satrlar, raqamlar saqlanadi. Noaniq yoki xorijiy shakllar qayd etiladi.
- Tahlilchi yangi lotin, eski lotindan yangi yozuvga moslashtirish va kirilldagi so‘z imlosini tekshiradi. Mazmun/fakt/grammatik tahlil qilmaydi.
- Taklif mavjud ehtimoliy xatolar qizil va osti chiziqli; variantlar pastda. Tuzatish faqat foydalanuvchi tanlagan joyga qo‘llanadi. Noma’lum ismlar yoki taklifsiz so‘zlar isbotlangan xato deb ko‘rsatilmaydi.
- Uzun matn alohida hisoblash jarayonida tekshiriladi; tahrirdan oldingi eskirgan natija qo‘llanmaydi.
- Kirill tekshiruvida qayta solishtirish mavjud: конститутсия shakli конституция deb yashirincha qabul qilinmaydi.

## Haqiqiy hajm va sifat

- Kaikki English/Russian Wiktionary Uzbek sections: jami 10 211 xom lug‘at yozuvi.
- Dastlabki filtrlashdan 9 314 yozuv, 8 035 noyob xom bosh so‘z qoldi; 897 yozuv dastlabki ko‘rikka ajratildi.
- Yozuv normallashtirishdan so‘ng 8 639 qabul qilingan manbali yozuv, 675 qo‘shimcha noaniq/noto‘liq yozuv ajratildi.
- Jamiyat lug‘atidan 6 520 noyob oddiy so‘z va 378 ism/geografik nom.
- 398 rasmiy imlo misoli bilan birlashtirilgan runtime lug‘at: **6 736 oddiy so‘z shakli**. Bu son generatsiya qilingan qo‘shimchali shakllarni o‘z ichiga olmaydi.
- 4 985 ot ildizi uchun cheklangan ko‘plik, egalik va kelishik mexanizmi. Fe’l turlanishlari, barcha o‘zlashmalar va barcha istisnolar qamrab olingan emas. Qo‘shimchali shakl rasmiy tasdiqlangan yangi lug‘at bosh so‘zi deb hisoblanmaydi.
- 386 aniq kirill–lotin mosligi. Bir ziddiyatli kalit (daryosining) avtomatik moslikdan chiqarildi.
- Har bir records.json yozuvida asl sahifa URL, manba, POS va mavjud sense IDs saqlanadi. Yangi lotin ekvivalenti barcha qabul qilingan yozuvlarga hisoblandi.
- Wiktionary turlanish jadvallari va oddiy korpus chastotalari to‘g‘ri imlo deb import qilinmadi.
- **Barcha o‘zbekcha so‘zlar qamrab olingan yoki mukammal aniqlikka erishilgan degan da’vo yo‘q. Mustaqil tilshunos ekspertizasi va tabiiy matn uchun precision/recall hali o‘lchanmagan.**

## Manbalar va huquqiy holat

- Rasmiy imlo: https://lex.uz/uz/docs/-1625271 — ot qo‘shimchalari uchun 35–37-bandlar.
- Alifbo o‘zgarishi: https://www.lex.uz/uz/docs/8548754 — O‘RQ-1184, 21.10.2026; kuchga kirish **22.04.2027**. Oldingi “faqat taklif, qonun tasdiqlanmagan” ma’lumoti endi eskirgan.
- https://kaikki.org/dictionary/Uzbek/ — English Wiktionary Uzbek sections.
- https://kaikki.org/ruwiktionary/Узбекский/ — Russian Wiktionary Uzbek sections.
- Wikimedia 01.10.2026 dump, Kaikki extraction 21.10.2026/18.10.2026, yuklab olish 24.10.2026. Xeshlar upstream/metadata.json da.

Wiktionarydan olingan va o‘zgartirilgan **ma’lumotlar paketi CC BY-SA 4.0** ostida. NOTICE.md, to‘liq LICENSE.txt, mualliflar tarixi uchun manba havolalari saqlangan va ilovadagi “Lug‘at manbalari va litsenziyalar” orqali ko‘rinadi. Ilova kodining litsenziyasi o‘zgartirilmadi.

Hunspell va Apertium GPL manbalari tadqiq qilindi, lekin ushbu Android aktivlariga kiritilmadi. Litsenziyasi noaniq akademik lug‘atlar ko‘chirilmadi. UzMorphAnalyser MIT manbasi ko‘rildi; kichik va ayrim shubhali shakllari borligi sabab bulk import qilinmadi.

## Fayllar

- lib/features/uzbek_transliterator.dart — mustaqil yozuv almashtirish.
- lib/features/uzbek_nominal_morphology.dart — cheklangan ot shakllari.
- lib/features/language_reference.dart — lug‘at va imlo takliflari.
- lib/pages/tools.dart — ikkita xizmat interfeysi.
- lib/features/home.dart — alohida O‘girish kartasi.
- data/uzbek_language/licensed/wiktionary/ — so‘zlar, ismlar, ot ildizlari, barcha yozuv ekvivalentlari, litsenziya va manbalar.
- tool/build_language_pack.dart — pinlangan manbalardan qayta yig‘ish. unified_lexicon.tsv — barcha qabul qilingan oddiy so‘zlar va ismlarning eski/yangi lotin, kirill va manba ustunlari (7 006 birlashtirilgan yozuv).
- pubspec.yaml — faqat zarur offline aktivlar; yangi runtime paket yo‘q.
- test/unified_language_test.dart, test/uzbek_transliterator_test.dart, test/language_tools_workflow_test.dart va moslangan mavjud sinovlar.

## Tekshiruv

**flutter analyze: xatosiz. flutter test: 143/143 o‘tdi. Android debug APK yig‘ildi.**

Yakuniy tekshiruv natijalari validation.json va yonidagi loglarda saqlanadi. Avtomatik sinovlar tabiiy matndagi 100% aniqlikni bildirmaydi. Androidda alohida karta → O‘girish → Shahar/Şahar natijasi, Tahlilchi → kitb qizil belgisi → kitob taklifini tanlash amalda tekshirildi. O‘girish samolyot rejimida ham ishladi. Yakuniy APKda Tahlilchi Shahxr xatosini qizil belgilab, Şahar taklifini samolyot rejimida chiqardi; 05-new-spelling-offline.png dalil. Uch yo‘nalishning to‘liq natijalari widget sinovida tekshirildi. Yangilash install -r bilan, ma’lumotlarni o‘chirmasdan bajarildi. iOS qurilmada tekshirilmadi: to‘liq Xcode muhiti mavjud emas.

Zaxira: /Users/macbookpro/Documents/ustoz_jurnalist_backups/language_unification_20261024_141053.tar.gz — .git bilan 1 689 arxiv yozuvi; build/.dart_tool qayta yaratiladigan kataloglari tashlab ketilgan.

Keyingi zarur sifat bosqichi: mustaqil tilshunos bilan bosh so‘zlar va morfologiyani tekshirish, litsenziyasi mos normativ lug‘at olish, mustaqil jurnalistik test korpusi bo‘yicha xato turlari va precision/recall o‘lchovi. Bajarilgan ishlar bundan ortiq sifat kafolatini bermaydi.
