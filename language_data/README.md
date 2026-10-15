# O‘zbek tili ma’lumotlari — 0.1.0-research

Bu tadqiqot va cheklangan boshlang‘ich ma’lumotlar paketi. Tayyor imlo tekshiruvchisi yoki universal transliterator emas. Flutter xizmatlariga ulanmagan.

## Huquqiy holat (2026-10-15 tekshiruvi)

Lex.uz’dagi 931-XII-son qonunning amaldagi olingan matni 1995-yil 6-maydagi 71-I tahririni, 26 harf va 3 birikmani ko‘rsatadi: https://lex.uz/uz/docs/-112286 . 2026-yil 7-iyuldagi 2301-V qaror qonunni Senatga yuboradi: https://lex.uz/uz/docs/-8413401 . Qarorning kuchga kirgan sanasi islohot qonunining kuchga kirish sanasi emas.

Senat 2026-yil 10-sentabrda qonunni ma’qullagan: https://www.senat.uz/plenary-sessions/post-6002 . Gov.uz to‘rtta o‘zgarishni va 28 harf + tutuq tarkibini tasdiqlovchi xabarni e’lon qilgan: https://gov.uz/oz/cirns/news/view/217333 . Ushbu tekshiruvda Prezident imzosi, yakuniy O‘RQ rekviziti, e’lon va kuchga kirish sanasi aniqlanmadi. “Islohot yo‘q” deb xulosa qilinmaydi; faqat kuchga kirishi tasdiqlanmagan. `proposed_latin` alohida tanlanadigan taklif profili, standart profil `old_latin`.

Oʻ→Ö, Gʻ→Ğ, Sh→Ş, Ch→Ç saqlanadi. `ng` yozuvdan o‘chirilmaydi; alohida birlik maqomidagi yakuniy qoidani tasdiqlovchi to‘liq qonun hali olinmagan. Hozirgi VM 339 qoidalarida 26-band ng va 32-band tutuqni tushuntiradi. 17-banddagi sʼh istisnosi Sh ga aylantirilmaydi. Unicode U+02BB va U+02BC saqlash siyosati muhandislik qarori; huquqiy matn aynan shu kod nuqtalarini majburiy belgilagan deb e’lon qilinmaydi.

## Natija

| Ko‘rsatkich | Son |
|---|---:|
| Tanlangan rasmiy misol attestatsiyalari | 525 |
| Manba va band bilan tekshirilgan noyob shakllar | 497 |
| Birlashtirilgan takror attestatsiyalar | 28 |
| Manbada topilmagan tanlangan shakl | 0 |
| Yangi taklif yozuvida o‘zgargan shakllar | 139 |
| Lotin↔kirill nazorat juftlari | 50 |
| Aniq morfologik misollar | 10 |
| Sun’iy imlo xatosi namunalari | 15 |
| Mustaqil mutaxassis ko‘rib chiqqan yozuvlar | 0 |

497 ta yozuv “497 ta lemma” degani emas. Ular so‘z, atoqli ot va ayrim qo‘shimchali shakllarni o‘z ichiga oladi. Barchasi rasmiy qoidadagi aniq misollarga mosligi tekshirildi; mustaqil lingvist ko‘rigi bajarilmadi. Yangi lotin shakllari qonun bilan tasdiqlangan lug‘at yozuvlari emas, taklif profili bo‘yicha hosila. 50 ta kirill jufti muhandislik nazorat uchun tanlangan; mustaqil kirill imlo lug‘ati bilan sertifikatlanmagan.

## Ajratilgan katta manbalar

Hunspell lotin: 95,108 qator; 93,589 noyob texnik nomzod; 1,509 takror qator; 10 texnik rad etish.
Hunspell kirill: 95,994 haqiqiy qator; sarlavha 95,995; 94,162 noyob texnik nomzod; 1,741 takror; 91 texnik rad etish. Sarlavha sonidagi 1 ta nomuvofiqlik qayd etilgan.
Jami 191,102 lug‘at qatori o‘qildi; 187,751 texnik nomzod ajratildi. Ular ikki yozuvdagi alohida yozuvlar: yig‘indini noyob o‘zbek so‘zlar soni deb bo‘lmaydi. Jami 101 texnik rad etish, 3,250 takror va 1 sarlavha nomuvofiqligi bor. Bu 3,352 ta qayd etilgan ma’lumot sifati hodisasi; imlo xatolari soni emas.
Apertium: 63,145 lexc qatori va 156 continuation lexicon. Grammatik transduser manbasi saqlandi, so‘zlar soni deb talqin qilinmadi.
GPL paketlari alohida; o‘zak paketga qo‘shilmagan. Tijoriy foydalanish litsenziya shartlari bilan mumkin, ammo manba kelib chiqishi va lingvistik tekshiruv hali to‘liq emas. 17 ta manbaning hajmi, kelib chiqishi, sana, litsenziya va qarori `research/sources.json` ichida. Noma’lum sanalar taxmin bilan to‘ldirilmadi.

## Tuzilma va offline format

- `core/lexemes.json`: 497 manbali yozuv, ikki lotin profili.
- `core/uzbek_seed.sqlite`: lexemes, morphology, equivalents, sources, metadata jadvallari.
- `core/morphology.json`: manbali 10 aniq asos–shakl misoli; barcha qo‘shimchalar generatsiyasi emas.
- `core/script_equivalents.json`: 50 eski/yangi/kirill juft.
- `core/script_profiles.json`: profil va huquqiy statuslar.
- `core/ambiguities.json`: noaniqlik va saqlab qolish siyosati.
- `core/error_examples.json`: 15 sun’iy test xatosi; kuzatilgan real xato deb belgilanmagan.
- `quarantine/`: tozalangan GPL nomzodlari va rad etish sabablari; core emas.
- `upstream/`: xeshga bog‘langan original lug‘at/transduser nusxalari va litsenziyalari.
- `research/`: manbalar, GitHub commit metama’lumotlari, rasmiy matnlar va yuklash manifesti.
- `tests/`: transliteratsiya, imlo va alohida qamrov sinovlari.
- `reports/`: aniq raqamli natijalar.
- `tools/`: audit uchun standart Python vositalari; production xizmati emas.
- `manifest.json`: versiya, xesh, status va yangilash qoidasi.

Core taxminan 0.52 MB. UTF-8 JSON va NFC; SQLite Android/iOS’da offline o‘qishga mos. Hozir mobil loyiha paketiga kiritilmagan va yangi Flutter paketlari qo‘shilmagan. Python faqat ma’lumot tayyorlash/tekshirishda kerak, telefon runtime’ida ishlatilmaydi.

## Takrorlash

Loyiha ildizida, internet talab qilmaydigan audit:

```sh
python3 language_data/tools/build.py
python3 language_data/tools/prepare_tests.py
python3 language_data/tools/validate.py
python3 language_data/tools/document.py
```

Upstream yangilash: avval litsenziya va yangi revisionni tekshirib, research metama’lumotlarini yangilang; keyin `fetch_sources.py` yordamida olish mumkin. Yuklashda TLS tekshiriladi. PyPI/GitHub ziddiyatlari yashirilmagan: Uzbek Text Tools uchun API 404, wordfreq uchun 401, PyPI v0.1.0 va indeksdagi v0.2 da’volari farqi qayd etildi.

## Sinov va haqiqiy imkoniyat

610 transliteratsiya regressiyasi — 600 ma’lum juft/qayta yozuv tekshiruvi + 10 ehtiyotkor holat — o‘tdi. Bu mustaqil tabiiy matn benchmark’i emas. 497/497 eski→yangi→eski qaytish, kolliziya 0. 45 imlo holati: 25 ma’lum so‘z, 15 sun’iy xato, 4 noma’lum nom/termin va 1 aralash yozuv. Status tekshiruvi o‘tdi; 15/15 sun’iy xatoda maqsad variant top-3 ichida.

Alohida rasmiy 38-banddagi 14 ta to‘g‘ri holdout so‘zda lug‘at qamrovi 0/14: bu kichik paketning aniq cheklovi. “Lug‘atda yo‘q” “xato” degani emas. Tabiiy jurnalistik matnlarda precision/recall yoki umumiy aniqlik foizi hisoblanmagan; bunday gold korpus yo‘q. 100% tabiiy aniqlik da’vo qilinmaydi.

Muhandislik reference faqat ma’lum to‘liq so‘zlarni almashtiradi. Begona yoki aralash tokenni saqlaydi va ogohlantiradi. Raqam, bo‘shliq, satrlar va tinish belgilari saqlanadi; tanilgan so‘z ichidagi apostrof profil bo‘yicha kanoniklashadi. Asl token va offset tashxis uchun yo‘qolmaydi. Bu universal transliteratsiya emas.

Noaniqliklar: e/ye va е/э; ц→s/ts; ь tushishi; ъ/tutuq; sher/sheʼr (ikkalasi ham kontekstga qarab to‘g‘ri; avtomatik almashtirilmaydi); sʼh/sh; ng va morfema chegarasi; xorijiy nomlar; aralash harflar; noodatiy katta-kichik harf; Unicode apostrof variantlari. Tasdiqlanmagan o‘zgartirish avtomatik qo‘llanmaydi.

## Keyingi texnik bosqich

1. Rasmiy imlo lug‘ati egalari bilan ma’lumot huquqlarini aniqlashtirish yoki alohida GPL paketini shartlari bilan tanlash.
2. Har bir lemma uchun so‘z turkumi, allomorf va istisno belgilarini qo‘shish; qo‘shimchani ko‘r-ko‘rona olib tashlamaslik.
3. Kamida 1,000 ta mustaqil jurnalistik gold holatni ikki tilshunos bilan ko‘rib chiqish; entity abstention, x/h, tutuq va chet terminlarini alohida o‘lchash.
4. Ma’lum juft jadvalidan umumiy transliteratsiya engine’iga o‘tishda lug‘at istisnolarini kengaytirish; noaniq so‘zlarga variant va sabab qaytarish.
5. Flutter integratsiyasi alohida ruxsatdan keyin. SQLite/assets versiyasini tekshirish, isolate’da audit/taklif qidiruvi va xeshli yangilanishlar rejasini qo‘llash.
6. Yangi alifbo profilini standart qilishdan oldin yakuniy qonun rekviziti, kuchga kirish sanasi va imlo qoidalarini yana tekshirish.
