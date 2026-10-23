# Ilovaga ulash — 2026-10-16

Tahlilchi foydalanuvchi so‘raganidek faqat taxminiy tuzatilgan yaxlit matn chiqaradi. So‘z/xato ro‘yxati va avtomatik originalni almashtirish yo‘q. Bir tahrir masofasida bitta nomzod bo‘lsagina draftga taklif qo‘yiladi; bir nechta nomzod, qisqa so‘z yoki noaniq yozuv o‘zgarmaydi. Bu kontekstni tushunadigan matn generatori emas. Yaqin yozuv bir xil ma’no yoki to‘g‘ri tuzatish kafolati emas; natija taxminiy deb belgilanadi.

398 rasmiy misol asset sifatida telefonga kiritildi. 497 shaklli eski asset va 50 juftli eski namuna faol yuklashdan chiqarildi, original fayllari saqlandi. GPL Hunspell/Apertium, UD korpusi va karantin APK ichiga olinmadi; tijoriy litsenziya mosligi hal qilingan deb e’lon qilinmaydi.

O‘girish umumiy o‘zbek kirill/lotin harf qoidalari, sh/ch, yo/yu/ya/ye, o‘/g‘, tutuq, s’h, e pozitsiyasi bilan ishlaydi. Katta/kichik harf, satr, raqam, emoji va tinish belgilari saqlanadi. URL, email va inline code o‘zgartirilmaydi. Aralash yozuv, noodatiy registr, ц/щ/ь/ы kabi bir qiymatli xaritasi bo‘lmagan tokenlar saqlanib, tekshirish uchun ko‘rsatiladi. Lug‘atda yo‘q so‘zlarni umumiy qoidalar bilan o‘girishni foydalanuvchi o‘chirishi mumkin; yoqilganda chet so‘zlar ham o‘girilishi mumkin va natijani tekshirish talab etiladi. Bu tarjima yoki barcha rus/chet terminlari uchun standart emas.

Yangi lotin taklifi alohida tanlanadi; standart yo‘nalish amaldagi lotin. Ö/Ğ/Ş/Ç normativ kuchga kirgan deb ko‘rsatilmaydi. Apostrof variantlari faqat lookup va o‘girishda kanoniklashadi; original kiritma saqlanadi.

Baza xotirada qayta ishlatiladi, ochilmasa qayta yuklash tugmasi bor. Natijani nusxalash mumkin. Matn yoki loyiha kodi tashqariga yuborilmaydi, yangi server yoki paket qo‘shilmadi. Backend, CV, reyting va profil kodi o‘zgarmadi. Integratsiyadan oldingi uch fayl nusxasi `integration_backup/`da.

Tekshiruv: `flutter analyze --no-pub` muammosiz; barcha 32 test o‘tdi; debug APK yig‘ildi. Testlar haqiqiy asset yuklash, kirill/lotin va apostrof variantlari, aralash Unicode, noaniq tokenlar, URL/email/code, asl matnni saqlash, yaxlit draft, nusxalash, eski natijani tozalash hamda mavjud navigatsiya/CV/profil regressiyalarini qamraydi. APK arxivida tilga oid faqat forms.json va NOTICE.md borligi tekshirildi. Eski PDF testi qayta yaratgan fayllar boshlang‘ich baytlariga qaytarildi.

Cheklovlar: hali 398 shaklli kichik ma’lumot, to‘liq morfologik lug‘at yo‘q; kontekstli imlo aniqligi o‘lchanmagan; yangi alifbo yakuniy huquqiy statusi tasdiqlanmagan; iOS qurilmada sinov bajarilmadi. 100% mukammal imlo tekshiruvchi deb atashga asos yo‘q. Avvalgi tadqiqot hisobotlari 2026-10-15 holati uchun tarixiy qayd hisoblanadi.

Android 16 / API 36 emulyatoriga APK `install -r` bilan o‘rnatildi, foydalanuvchi ma’lumotlari o‘chirilmadi. Bosh sahifa va Tahlilchi ochildi. Real sahifada `kitb` kiritilganda original `kitb` saqlanib, Taxminiy matn bo‘limida `kitob` chiqdi; so‘zlar ro‘yxati yo‘q. Semantik dalil `android_smoke.xml`da. Sovuq ochilish ushbu emulyatorda sekin bo‘ldi; fizik qurilmadagi tezlik baholanmagan.
