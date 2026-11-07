# Qabul mezonlari — 2026-11-07

O‘TDI = ko‘rsatilgan test darajasida; haqiqiy hisob/qurilma o‘rnini bosmaydi.

| Band | Holat va dalil |
|---|---|
| Ikki aniq variant | O‘TDI: USTOZ_VARIANT, product_variant_test.dart |
| Mini App ikki tab | Widget sinovi O‘TDI; brauzer dalili BROWSER_RESULTS.json |
| CV/Media/Profil/chat/admin eski navigatsiya | Umumiy type guard va nomli route fallback; widget/brauzer sinovlari |
| Mini App xizmat akkaunt menyusi | Kod mavjud; real Telegram login/o‘chirish MUHIT YETISHMAYDI |
| Store to‘liq navigatsiya | 5 tab va mavjud xizmatlar widget regressiyasi O‘TDI |
| Intro → login → shell | Startup state-machine O‘TDI; real provider login MUHIT YETISHMAYDI |
| Sessiya tiklash/expiry | Native secure storage saqlangan; expiry tokenni bekor qiladi, lokal draft qoladi. Real qurilma sinovi MUHIT YETISHMAYDI |
| Akkauntsiz/offline vositalar | Aniq tanlov orqali cheklangan Ustaxona/Kurslar; server huquqi berilmaydi |
| Telegram HMAC/Google verifier | Mavjud backend regressiyalari O‘TDI; real provider sinovi bajarilmadi |
| Apple login | O‘TMADI: Sign in with Apple tugallanmagan, iOS sozlamalari yo‘q |
| Hisob bog‘lash/logout/o‘chirish/blok | Backend fixture regressiyalari O‘TDI; real hisob o‘chirilmadi |
| Superadmin | Read-only 1 rol bor; qayta berilmadi/o‘zgartirilmadi |
| Ikonka | Android/adaptive/iOS/PWA vektor manbadan render; 1024 PNG RGB. Real launcher sinovi MUHIT YETISHMAYDI |
| Intro offline/reduced-motion | Widget testlari O‘TDI; original HTML/ZIP nusxalari saqlangan |
| Chat 2 haqiqiy hisob | MUHIT YETISHMAYDI; fixture ikki foydalanuvchi testi o‘tdi, real deb e’lon qilinmaydi |
| Chat retry/pagination/RAM | Retry ID unit va backend before/after/limit testlari O‘TDI; 200 xabar RAM cap |
| Chat UI/klaviatura | Alohida pastki composer, bounded ListView; real telefon klaviatura sinovi bajarilmadi |
| Chat moderatsiya | Report/block/admin/5 soniya limit fixture testlari O‘TDI; inson javob berish tartibi ochiq |
| Filtr | 5 tokenli boshlang‘ich denylist, punctuation/case/zero-width testi O‘TDI; to‘liq o‘zbekcha haqorat filtri emas |
| Kurs/progress | Mavjud darslar va ID saqlangan; regressiyalar O‘TDI. Hamma alohida ombor cloud sync’i to‘liq emas |
| Til yadrosi | Algoritm/litsenziya bazasi o‘zgarmagan; umumiy testlar ichida til regressiyalari O‘TDI |
| CV 3 bosqich/10 PDF | Mavjud exporter qayta test qilindi, yangi test PDFlar arxivda; real iOS export MUHIT YETISHMAYDI |
| Media | Mavjud haqiqiy kanal snapshot/URL oqimi saqlangan; tashqi xizmat uzilishi mumkin |
| Android | Yangi store release build natijasi TEST_RESULTS.json; real qurilma topilmadi |
| iOS | Xcode/Developer/provisioning yo‘q: archive/IPA MUHIT YETISHMAYDI |
| Do‘kon review | O‘TMADI: Apple 4.8, haqiqiy login/device, moderation xizmat tartibi, Console metadata/Data Safety ochiq |
| Nashr | Production deploy, bot sozlamasi, Neon migratsiyasi BAJARILMADI |
| Yakuniy arxiv | Source, lockfile, existing migrations, ikonka, original manba, qo‘llanma, testlar, SHA-256; natija tashqi manifestda |

Bu nomzodni barcha platformalarda yakuniy do‘kon relizi deb atash mumkin emas. Tashqi hisob/qurilma va review bandlari yopilmaguncha ommaga chiqarilmasin.
