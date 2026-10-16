# Arxitektura

Bu generativ AI/ML emas: qurilma ichidagi deterministik, izohlanadigan tavsiya algoritmi. Hech qanday tarmoq mijoziga ega emas.

1. Memory: typed ActivityEvent, sana, barqaror ID, recommendation/feedback va preferences. Shaxsiy ism/CV matni o‘z eski modelida, kuzatuvga olinmaydi.
2. Analysis: mavzu bo‘yicha javoblar, faoliyat qiziqishi, takrorlash, tugallanmagan faoliyat, kunlar va yaxshilanish; kam dalilda ishonch past.
3. Decision: faqat mavjud metadata, konfiguratsiyali omillar va qat’iy xavfsiz eligibility. Tartib teng bo‘lsa kontent IDsi — tasodif yo‘q.
4. Recommendation: mavjud bosh sahifada bitta Bugungi qadam, sabab, ochish/o‘tkazish. Haqiqiy ID bo‘yicha yo‘naltirish.
5. Feedback: taklif ochilishi, rad etilishi, faoliyat tugashi; takroriy hodisalarni ajratish.

LocalRecommendationStrategy kelajakdagi qurilma ichidagi model uchun almashtirish chegarasi. Hozir ML paketi/modeli yo‘q. Xuddi shu katalog va testlar orqali kelajak modelni qoidaviy baseline bilan solishtirish mumkin. Tavsiya texnik bahosi CVning 100 ballik reytingiga tegmaydi.

DemoState yagona userId va saqlash navbatini saqlaydi; alohida ikkinchi foydalanuvchi bazasi yo‘q. Mavjud schemaVersion=1 snapshotga ixtiyoriy coreVersion=1 maydoni qo‘shiladi. Yo‘q bo‘lsa tarixiy mavjud faktlar ID orqali bir marta import qilinadi; tashriflar yoki xaridlar to‘qilmaydi. Noto‘g‘ri/future core format asl snapshotni o‘zgartirmasdan readOnly holatga o‘tadi. .previous nusxa avtomatik xavfli ustidan yozilmaydi.

Tiklash tartibi: o‘qish buzilsa ilova readOnly holatda asl faylni saqlaydi. Avval asosiy, .previous va .pending fayllarni alohida nusxalang. .previous ni boshqa manzilda JSON/schema tekshiruvi va DemoState.restore orqali tasdiqlang, so‘ng foydalanuvchi tanlagan nusxadan lokal tiklang. Ushbu topshiriqda mavjud shaxsiy fayl ustidan avtomatik tiklash yoki tozalash bajarilmaydi. Ilovadagi tarixni tozalash faqat sog‘lom snapshotda ishlaydi; buzilgan bazaga yozmaydi.
