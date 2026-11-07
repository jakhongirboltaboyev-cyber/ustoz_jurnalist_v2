# O‘rnatish, admin va chiqarish

Mini App paketidagi web/ katalog — static Flutter release. FastAPI bilan bir xil HTTPS origin’dan xizmat qildiriladi. Docker build ham miniapp variantini tanlaydi. Serverning mavjud DATABASE_URL, TLS verify-full, HTTPS origin, Telegram webhook secret va Google sozlamalari o‘zgarmasin.

Do‘kon APK/AAB store variantida. Akkaunt bilan kirgach mavjud to‘liq navigatsiya ochiladi. Administrator paneli faqat backend tasdiqlagan rol bilan ko‘rinadi. Klientga role yoki username yozib admin berilmaydi.

Moderator: chatdagi shikoyatlar mavjud boshqaruv panelida; o‘chirish audit bilan serverda bajariladi. Foydalanuvchi boshqa ishtirokchini bloklay oladi. Botni ochadigan aloqa havolasi insonning javob berish xizmatini avtomatik yaratmaydi. Egasi murojaatlarni qabul qilish va javob muddatini belgilashi kerak.

Rollback: yangi branch alohida; original ishga tegilmagan. Production hali o‘zgartirilmagan. Keyingi nashrda oldingi Live commitni qayta deploy qilish mumkin; yangi chat cursor parametri additiv va mavjud klientga mos. Ma’lumotlarni rollback uchun o‘chirish/migratsiyani orqaga qaytarish kerak emas.

Hisob o‘chirish — foydalanuvchi AccountPage’da alohida tasdiqlaydi. Sinov maqsadida egasining real hisobini o‘chirmang. Real ikki hisobli chat uchun egasi nazorat qiladigan alohida hisoblar ishlatilsin; fixture/token bilan testni haqiqiy provayder sinovi deb atamang.
