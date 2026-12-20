# Yakuniy sinov va topshirish — 2026-yil 8-noyabr

Kod va jonli server commit: `e9379df5baf0dab27fc6ba46c8a134b3b3429d90`. GitHub Actions ikkala job, shu jumladan to‘liq Docker build muvaffaqiyatli. Render deploy `dep-dbnob095efls73btc4f0`: **Live**.

## O‘TDI

- Flutter analyze: xatosiz. Flutter test: **399**. Mini App alohida variant: **8**.
- Izolyatsiyalangan PostgreSQL’da backend va skriptlar: **203**; 2 subtest. SQLite qayta sinovi: 199 o‘tdi, 4 PostgreSQL testi o‘tkazib yuborildi. Bu 4 test PostgreSQL yugurishida o‘tdi.
- Browser cache: 1 test. Mini App Web release, APK, AAB va iOS Simulator debug build yig‘ildi.
- APK original signing sertifikatiga mos, AAB imzosi yaroqli. Kalit va parol tarqatiladigan paketga kiritilmadi.
- Android’da final APK o‘rnatildi, login ekrani chiqdi; host GPU bilan ANR kuzatilmadi. Internet o‘chirilganda Ustaxona, Kurslar va kurs modullari ochildi, orqaga qaytish ishladi.
- iOS Simulator’da yakuniy ilova ochildi. Bu fizik qurilma uchun imzolangan IPA emas.
- Mahalliy va jonli Chrome’da Mini App faqat Ustaxona/Kurslar; CV, Media, chat, Profil, Reyting deep-linklari rad etildi. JavaScript xatosi yo‘q. Skrinshotlar `screenshots/` ichida.
- Jonli `/ready`, `/health`, `/privacy.html`, `/v1/news`: 200; `/v1/me`, `/v1/community/messages`: 401. Tekshiruv GET’lari production ma’lumot yaratmagan. Deploydan keyingi error loglari: 0.
- 10 CV shabloni va uzun matn PDF eksporti avtomatik testdan o‘tdi; generatsiya qilingan fayllar alohida test namunalari, production foydalanuvchi hujjatlari emas.
- Lokal zaxira hash va Git bundle restore tekshiruvlari o‘tgan. Eski ikkala klon arxivlandi, barcha commitlar canonical repo’da saqlandi. `.env`, `telegram.env`, signing konfiguratsiyasi o‘zgarmagan.
- Neon deploydan oldin va keyin bir xil: `0004_community`, 16 jadval, 1 foydalanuvchi. Production migratsiyasi bajarilmadi. Neon backup branch ready.

## O‘TMADI, KEYIN MUQOBIL MUHITDA O‘TDI

SwiftShader rejimidagi Android AVD native grafik boshlanishida qotdi, ayrim tizim diagnostikalari ham timeout berdi. Ilova manbasidagi barcha platformalar rendererini dalilsiz o‘chirish o‘rniga, test AVD host GPU’da qayta ishga tushirildi. Shu yakuniy APK haqiqiy ekranlarga o‘tdi. Dastlabki `android-final.png` — muvaffaqiyatsiz grafik urinish dalili; `android-final-host.png` — muvaffaqiyatli yakuniy Android ekrani.

## TEKSHIRILMADI / TASHQI TO‘SIQLAR

- Fizik Android/iOS login, sessiya tiklanishi va mobil PDF share: foydalanuvchida hozir telefon yo‘q.
- Haqiqiy Google/Apple akkaunt login, ikki hisobli chat/moderatsiya va ikki qurilmali bog‘lash. Avtomatik sinovlardagi sintetik provider dalillari haqiqiy hisob sinovi hisoblanmaydi.
- Apple Developer jamoa, provisioning va iOS Google client ID hali sozlanmagan. Apple default o‘chiq. Qurilmaga imzolangan IPA/App Store paket tayyor deb e’lon qilinmaydi.
- Production’da haqiqiy admin yangilik chiqarish sinovi bajarilmadi: mavjud hisob va kontentga soxta test yozuvlari qo‘shilmadi. Izolyatsiyalangan server testlari authorization, preview va tartiblashni tekshiradi.
- Fizik Telegram WebView sinovi bajarilmadi; jonli release haqiqiy Chrome’da tekshirildi.
- Neon backup’ni qayta restore qilish ushbu bosqichda bajarilmadi. Lokal arxiv/Git restore va alohida PostgreSQL migratsiya testlari buning o‘rniga ko‘rsatilmagan.

Do‘konlarga nashr qilinmadi. Tashqi account-deletion request yo‘li, haqiqiy moderator aloqa tartibi, provider sozlamalari va real qurilma sinovlari App Store/Google Play nashridan oldin yakunlansin. Hech qanday nol-xato yoki store tasdig‘i kafolati berilmaydi.
