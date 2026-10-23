# Tadqiqot natijasi

2026-10-15, Asia/Tashkent. Boshlang‘ich Git toza, HEAD 1985f931a62903c68d63de482e3da853e7dc31bd. Mavjud ishlar va eski loyihalar saqlandi. Faqat `data/uzbek_language/` yaratildi; tarmoqda faqat ochiq manbalarni olish ishlari bajarildi, loyiha kodi yuklanmadi.

## Real qamrov

Rasmiy VM 339 matnida apostrof variantlarini tenglashtirib, so‘z chegarasi bilan qayta topilgan 398 shakl. Bu to‘liq lug‘at, mustaqil lingvist ko‘rigi yoki barcha qoidalar bajarilishini isbotlamaydi. Oldingi hosilalar karantinda. Aniq raqamlar `coverage.json`da; ikki yozuvdagi qatorlar yig‘indisi noyob so‘zlar soni emas.

| Manba | Sifat va foyda | Huquq / qaror |
|---|---|---|
| [VM 339](https://lex.uz/uz/docs/-1625271) | 82 band; normativ lotin imlosi | Rasmiy hujjat; faqat matn misollari ajratildi |
| [931-XII](https://lex.uz/uz/docs/-112286) | Olingan tahrir 26 harf + 3 birikma | Normativ tayanch; yangi kuchga kirish qayta tekshiriladi |
| [u2b3k Hunspell](https://github.com/u2b3k/uz-hunspell) | Lotin/kirill, affiksli keng nomzodlar; leksik to‘g‘rilik ekspertizasi yo‘q | GPL-3.0; alohida nusxa |
| [kmashrab](https://github.com/kmashrab/uzbek-wordlist) | Kirill wordlist tarixi; yangilik saytlari kelib chiqishi; pinned branchda tayyor lug‘at yo‘q | GPL-2.0-or-later; faqat notice va README |
| [Apertium](https://github.com/apertium/apertium-uzb) | lexc/twol morfotaktika; kompilyatsiya va lingvistik benchmark bajarilmadi | GPL-3.0; alohida nusxa |
| [UzMorphAnalyser](https://github.com/UlugbekSalaev/UzMorphAnalyser) | Affiksga asoslangan tahlil; stemming har doim imlo dalili emas | MIT matni bor, ammo shablon copyright va lug‘at kelib chiqishi noaniq; karantin |
| [UD Uzbek-UT](https://github.com/UniversalDependencies/UD_Uzbek-UT) | Yangilik/badiiy matn, morfologik annotatsiya; imlo gold emas | CC BY-SA 4.0; revisionga bog‘langan test va notice olindi |
| [Uzbek-spell](https://uzbek-spell.github.io/) | Mualliflar PoC deb ogohlantirgan; branchda tayyor lug‘at olinmadi | Aniq qayta foydalanish litsenziyasi topilmadi |
| Akademik imlo lug‘atlari, Imlo.uz, Soztarkibi | Kuchli tekshirish nomzodlari; hajmlari oldingi reyestrda deklaratsiya sifatida | Tijoriy ommaviy reuse tasdiqlanmagan; import qilinmadi |
| UzCrawl, OSCAR, Wikipedia chastotasi | Tabiiy matn sinovi uchun nomzod; xatolar/chastota normativ emas | Matnlarning huquqi alohida; asosiy lug‘atga olinmadi |

## Alifbo statusi

[Senat haqidagi davlat xabari](https://gov.uz/oz/cirns/news/view/217333) 2026-09-10dagi ma’qullashni bildiradi. Bu yakuniy imzolangan qonun, e’lon va kuchga kirish sanasini tasdiqlamaydi. Yakuniy O‘RQ topilmadi; bu uning mavjud emasligini isbotlamaydi. Ö/Ğ/Ş/Ç faqat alohida taklif profili. Yangilangan to‘liq imlo va ng maqomi ochiq masala. Kirill 1956 normativ hujjatining ishonchli original raqamli nusxasi olinmadi.

## Cheklov va keyingi talablar

To‘liq tijoriy foydalanishga huquqi aniqlangan, ekspert tekshirgan katta lemma bazasi yo‘q. Tabiiy jurnalistik imlo gold korpusi, precision/recall va kontekstli transliteratsiya benchmarki yo‘q. UD READMEda annotatsiya qo‘lda/native deb ko‘rsatiladi; maqola qo‘lda/avtomatik usullar aralashmasini tasvirlaydi — oldingi reyestrdagi avtomatik lemmatizatsiya haqidagi baho soddalashtirilgan. Snapshotning amaldagi sanasi yangi API qaydida, repo push sanasi lemma yangilanish sanasi emas.

Asl lug‘atlarni Hunspell yoki HFST bilan ishga tushirib tekshirish bajarilmadi. Eski 610 regressiya haqidagi da’vo bu bosqichda qayta bajarilmadi. Ma’lumot xeshlari va mavjud loyiha fayllari alohida tekshirildi. Ishlab turgan xizmatlar, UI, backend, CV va reytingga o‘zgarish kiritilmadi.

GPL/CC BY-SA tijoratni avtomatik taqiqlamaydi; ilovaga birlashtirish va tarqatishdan oldin moslik, attribution, tegishli source va ShareAlike majburiyatlarini aniq baholash zarur. Litsenziya mavjudligi har bir lug‘at elementining kelib chiqishi tekshirilganini anglatmaydi.

## Qayta tekshiruvdagi farq

Oldingi 497 shakldan 398 tasi hozirgi qat’iy so‘z-chegarali tekshiruvda topildi, 99 tasi tasdiqlanmadi va karantinda qoldi. Bu 99 shakl noto‘g‘ri degani emas: format, matn ajratish va token chegaralari ham sabab bo‘lishi mumkin. Oldingi sonni yangi tekshiruv natijasi sifatida takrorlamadik. `coverage.json` unmatched IDlarni saqlaydi. Hunspell noyob string sonlari ham eski tozalangan nomzod metrikasi bilan aynan bir o‘lchov emas.
