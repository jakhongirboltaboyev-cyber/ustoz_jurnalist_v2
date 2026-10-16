# Hodisalar va maxfiylik shartnomasi

ActivityEvent: id, contentId, sessionId, mahalliy calendar day, timestamp, enum type, enum activity kind, topicId→boolean outcomes. Erkin payload/foydalanuvchi matni maydoni yo‘q. Timestamp tartibni, alohida local day esa o‘sha tashrif kunini saqlaydi; sana hisoblari UTC kalendar arifmetikasi bilan DSTdagi 23/25 soatga bog‘lanmaydi.

- Tashrif: har sessiyada; faol kun sana bo‘yicha deduplikatsiya qilinadi.
- Test: start ID, attempt ID orqali completion, topicId bo‘yicha to‘g‘ri/xato. Savolning shaxsiy yozma javobi yo‘q.
- Mini dars/legacy dars: haqiqiy lesson ID, start/completion. Rebuild yangi start emas.
- Fake News: faqat mavjud source-v1 demo. Raundning session IDsi va source mavzu natijasi; real yangilik da’vosi yo‘q.
- Kurs: mavjud course ID ochilishi va alohida ixtiyoriy interest; hech qachon purchase emas.
- Media: katalogdagi material ID ochilishi/saqlanishi, erkin title/text emas.
- CV: cv-profile ID va tugallanganlikning bool holati; ism/email/telefon/CV matni olinmaydi.
- LEGO: faqat service-open ID, qobiliyat/interes matni kuzatuvga kirmaydi.
- Tahlilchi/O‘girish: faqat xizmat kirishi uchun chegaralar; matnlar olinmaydi, xizmatlar ushbu vazifada tuzatilmaydi.
- RecommendationDecision: content ID, rule version, aniq sabab, hissa omillari va evidence event IDlari.
- Feedback: accepted/dismissed/completed; decision+kind ID takroran hisoblanmaydi. Accepted va dismissed bir decision uchun qarama-qarshi holat bo‘la olmaydi.

Core shaxsiylashtirishni tozalash learning/CV/PDF/LEGO yoki mavjud reyting tarixini o‘chirmaydi. Core to‘liq tozalanadi, import marker eski natijalarni qayta yig‘ishni to‘sadi. O‘chirish/yoqish sozlamasi mavjud. Ma’lumot shifrlanmagan app-private faylda, bulutga yuborilmaydi. Tavsiyalar algoritmi 90 kunlik lokal kuzatuv oynasini ishlatadi; umumiy auditoriya analitikasi emas.

FileRepositoryning asosiy snapshot va .previous xavfsizlik nusxasi oldingi versiyani vaqtincha saqlaydi; shaxsiylashtirishni o‘chirish amali ikkita ketma-ket tozalangan snapshot bilan .previous dagi eski core ni ham chiqarishi kerak. Bu qurilmadagi OS backup yoki tashqi zaxirani avtomatik o‘chirmaydi.
