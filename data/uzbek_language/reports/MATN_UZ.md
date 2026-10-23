# Matn.uz tadqiqoti va Tahlilchi — 2026-10-16

## Tekshirilgan manbalar

- https://matn.uz/ — indekslangan sahifada 5000 belgili kiritish, Tekshirish, lotin/kirill vositalari, lug‘at va API havolasi mavjud. Bu matnni tahrirlashga mo‘ljallangan xizmat; bizning 398 shaklli namuna bilan sifat jihatidan teng deb ko‘rsatilmaydi.
- https://matn.uz/news — xizmat REST API mavjudligini e’lon qiladi; bunday e’lon joriy endpoint va autentifikatsiya sxemasini tasdiqlamaydi.
- https://t.me/s/matnuzofficial?before=50 — loyiha kanalida xato so‘zlarni belgilash, variantlar, transliteratsiya va so‘z ma’lumotlari sanalgan; rasmiy API havolasi https://matn.uz/api . Ariza havolasi ham bor; hech qanday ariza yuborilmadi yoki kelishuv qabul qilinmadi.
- https://matn.uz/api — olingan indeks matni faqat Loading; API kontrakti olinmadi.
- https://www.tilim.uz/userpolicy/ — Matn.uz nomini ishlatgan siyosat nusxasi API uchun maxsus kelishuvni qayd etadi; bu boshqa domen ekanligi sababli joriy Matn.uz shartlarining tasdiqlangan nusxasi deb qabul qilinmadi.

Jonli tekshiruv: brauzer net::ERR_CERT_DATE_INVALID, TLS tekshiruvchi curl certificate has expired qaytardi. Sertifikat tekshiruvi chetlab o‘tilmadi; yashirin endpoint taxmin qilinmadi. Saytning interaktiv xato belgilashi, joriy javob formati, token/offset birligi, limitlar, token siyosati, matn saqlanishi va tijoriy integratsiya shartlari tekshirilmadi. Sayt kodi yoki lug‘ati ko‘chirilmadi. Foydalanuvchi matni Matn.uz’ga yuborilmadi.

Foydalanuvchi dastlab API ma’lumoti bor variantini tanladi, ammo aniq hujjat havolasi va lokal fayl yo‘li so‘ralganda bilmasligini bildirdi. Shu sababli API kirishi mavjudligi tasdiqlanmagan; hech qanday kalit yoki hujjat olinmadi. Haqiqiy Matn.uz integratsiyasi shular va xizmatning tasdiqlangan HTTPS ulanishini kutmoqda. UI ichida Matn.uz ulanmagani ochiq ko‘rsatilgan.

## Hozir bajarilgan tuzatish

Tahlilchining matn maydonida ehtimoliy imlo xatosi qizil rang va to‘lqinli tagchiziq bilan belgilanadi. Tahrir maydonidagi asl matn avtomatik almashtirilmaydi. Belgilangan joyni tanlash va variant tugmasi orqali faqat o‘sha occurrence almashtiriladi; keyin qayta tekshiriladi. Bir so‘z ikki joyda bo‘lsa, boshqasining offseti yangilanadi. Taxminiy yaxlit matn ham saqlangan.

398 shaklli baza tufayli topilmagan har qanday so‘z qizartirilmaydi: yaqin variant mavjud tokenlar ehtimoliy, aralash alifbo tokenlari tekshiriladigan joy sifatida belgilanadi. Boshqa noma’lum so‘zlar uchun xulosa yo‘qligi ko‘rsatiladi. Bu to‘liq Matn.uz tekshiruvi yoki barcha xatolar aniqlanishi kafolati emas.

Belgilar UTF-16 original offsetlarida chiziladi; emoji oldidagi offset, takror so‘z, matn o‘zgarganda eski belgilarni tozalash, IME composing va noma’lum nomlar alohida sinovdan o‘tdi. UI nusxasidagi kitb qizil, to‘g‘ri kitob oddiy rangda. Rasm: spelling-highlight-preview.png (widget rendering, Android screenshot deb belgilanmaydi).

Tekshiruvlar: flutter analyze muammosiz; 28 ta tegishli UI/transliteratsiya/imlo regressiyasi o‘tdi; yangi beshta highlight testi ham alohida o‘tdi. Android debug APK qayta yig‘ildi. Yangi paket, server yoki tarmoq mijoz qo‘shilmadi. Oldingi bosqich fayllari highlight_backup ichida saqlandi.
