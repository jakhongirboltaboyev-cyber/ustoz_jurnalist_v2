# 3-bosqich auditi va reja

Boshlang‘ich commit: 34ac3ed817e5f7951117845535b7b92c21ed4e20. Git tarixidagi obyekt va 791 faylli, SHA-256 bilan tekshirilgan tashqi zaxira tasdiqlandi. Boshlang‘ich working tree toza edi.

Branch: feature/ecosystem-stage3. Eski loyihalar ishlatilmaydi va tashqi Git remote yaratilmaydi.

Boshlang‘ich holat: 5 asosiy navigatsiya sahifasi, uchta kurs, sessiya xotirasidagi demo profil, haqiqiy AI/tarjima bo‘lmagan formalar. Kunlik test, doimiy saqlash, LEGO va PDF yo‘q edi. Backend, maxfiy kalitlar yoki server konfiguratsiyasi topilmadi.

Tasdiqlangan rasmning yangi ustuvorligi: original logo, original kapalak dekor, uch tezkor karta va sariq/pushti/yashil PageView. Oldingi ikonali bosh sahifa bu tasdiqlangan resurslarga mos emas edi. Yangi fayllar bevosita foydalanuvchi bergan PNG’lardan ko‘chirildi; original geometriya/rang o‘zgartirilmadi. Tayyor interfeys rasmi asset qilib ishlatilmadi.

Reja: resurslar va navigatsiya; ID asosidagi savol–mavzu–dars–kurs modeli; kunlik natija va qayta mashq; lokal saqlash; shaxsiy CV/LEGO; offline PDF; maxfiy ochiq DTO va reyting siyosati; testlar va Android skrinshotlari.

Strategik cheklov: tasdiqlangan ball formulasi yo‘q. Shuning uchun ball yig‘ilmaydi, faqat manbali va deduplikatsiyalangan potensial RatingEvent yoziladi. TOP-5 aniq belgilangan namunaviy akkauntlar. Global yagona nik va ishonchli natija kelajakdagi server tomonidan tekshirilishi kerak. Server portlari ochilmaydi.

PDF eksportida lotin/kirill Unicode belgilarini chizish uchun PDF’ga alohida Noto Sans OFL shrifti tanlandi; mavjud UI Roboto uslubi saqlandi. docs/stage3/pdf dagi hujjatlar sun’iy demo ma’lumot bilan yaratilgan QA fixture, haqiqiy CV emas.
