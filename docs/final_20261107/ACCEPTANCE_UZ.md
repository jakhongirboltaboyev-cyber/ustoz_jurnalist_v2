# Qabul mezonlari — mustaqil tekshiruv

**O'TDI** faqat ko'rsatilgan test darajasini anglatadi. Avtomatlashtirilgan fixture haqiqiy akkaunt/qurilma sinovi emas.

| Talab | Holat | Dalil / cheklov |
|---|---|---|
| Mini App faqat Ustaxona va Kurslar | O'TDI | Variant testi, Chrome smoke, eski CV deep-link rad etildi |
| Eski URL/marshrut olib tashlangan bo'limni ochmasin | O'TDI | Umumiy route guard testi va `#/cv` browser testi |
| Store ilovasining haqiqiy funksiyalari saqlanishi | QISMAN O'TDI | To'liq variant Flutter suite o'tdi; qurilma/provider sinovi yo'q |
| Logo introda ko'rinishi | O'TDI | Mini App brauzer skrinshotlari; store Android/iOS splash vizual sinovi yo'q |
| Telefon ikonka/splash | TEKSHIRILMADI | Android UI ANR va Xcode yo'qligi sabab qurilmada ko'rilmadi |
| Intro → kirish → sessiyani tiklash | QISMAN O'TDI | State-machine regressiyalari o'tdi; real Google/Telegram kirish bajarilmadi |
| Sessiya expiry/403 | O'TDI (avtotest) | Token/role faolsizlanishi testlandi; real provider expiration TEKSHIRILMADI |
| Ishlamaydigan provider-link tugmalari | O'TDI | Qo'llab-quvvatlanmagan amallar UI'da yo'q; widget regression testi |
| Soxta akkaunt/chat/reyting bo'lmasligi | O'TDI (kod/test darajasi) | Fixture akkauntlar faqat testda; production admin huquqi o'zgartirilmadi |
| Chat ikki haqiqiy akkaunt, shikoyat/blok/moderatsiya | TEKSHIRILMADI | Backend ikki fixture bilan O'TDI; haqiqiy provider/account yo'q |
| Hisob bog'lash tasdig'i, konflikt va ma'lumot ajratilishi | TEKSHIRILMADI | Ikki haqiqiy provider hisobi bilan tekshirilmagan |
| Barcha modul progressi qurilmalararo sync | O'TMADI | Notiqlik/Abituriyent/Journey omborlari server snapshot'iga ulanmagan |
| CV uch bosqichi va 10 shablon | QISMAN O'TDI | 10 PDF va uzun lotin/kirill matn eksporti testlandi; real UI/share sheet yo'q |
| CV haqiqiy PDF yuklash/ulashish | TEKSHIRILMADI | Backend vaqtinchalik `no-store` yetkazish testi o'tdi; qurilma yo'q |
| Yangiliklar va tashqi rasmlar | O'TDI (read-only sample) | Endpoint 200; Telegram linklar 200; bir rasm 206 `image/jpeg`; boshqa barcha linklar tekshirilmagan |
| Vaqtinchalik web cache | O'TDI | Chrome'da eski Flutter worker/cache olib tashlandi, user cache va unrelated worker saqlandi |
| Kichik ekran/offline | O'TDI (Mini App browser) | 320×568, offline'da kurs tab ishladi; sekin tarmoq cold-start TEKSHIRILMADI |
| Katta shrift/klaviatura | TEKSHIRILMADI | Haqiqiy Android/iOS font scaling va IME yo'q |
| Android release APK/AAB | O'TMADI | Yangi imzo uchun tashqi signing properties va app ID yo'q |
| iOS build, login va eksport | O'TMADI | Xcode/Apple hisob/provisioning yo'q; Apple login to'liq emas |
| Do'kon uchun tayyorlik | O'TMADI | Android imzo, iOS login, haqiqiy hisob/moderatsiya va cross-device sync ochiq |
| Production deploy/Neon/bot mutatsiyasi | BAJARILMADI | Faqat read-only yangilik GET bajarildi; deploy va yozuv yo'q |

Xulosa: Mini App web build va avtomatlashtirilgan tekshiruvlar tayyor, lekin nomzod barcha mahsulot mezonlarini bajarmaydi. Android/iOS do'kon relizi, haqiqiy akkauntlar va to'liq sinxronlash yopilmaguncha “hammasi tayyor” deyish mumkin emas.
