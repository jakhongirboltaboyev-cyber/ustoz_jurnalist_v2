# Mustaqil sinov hisoboti — 2026-11-07

## Natijalar

| Tekshiruv | Holat | Dalil / izoh |
|---|---|---|
| Berilgan ZIP CRC va manifest | O'TDI | 1,451 yozuv tekshirildi; SHA-256 `f4e62e972e32e2b3caadd54b78ba8d272c9363ce3dabbdd6f1342b22b68a21de` |
| Nomзод Git branch/commit | O'TDI | `feat/final-product-variants-20261107`, kod `02d44c1`, hisobot `cf47ac3`; nomzod manba arxiv bilan solishtirildi |
| Asl loyiha va ish nusxasi himoyasi | O'TDI | Asosiy loyiha o'zgarmadi; tekshiruv alohida worktree'da |
| `flutter analyze` | O'TDI | Xato topilmadi |
| To'liq Flutter suite | O'TDI | 390 test |
| Mini App variant suite | O'TDI | 8 test |
| Backend va build skriptlari | O'TDI | 167 test, 2 subtest; 1 deprecation warning |
| Mini App release web build | O'TDI | Build commit `f521231d51fb674c7891bc4f5c5047f2a3f3985d` |
| Mini App browser smoke | O'TDI | Ikki yo'nalish, nashr qilingan kurslar, eski CV deep-link rad etildi, 0 JS xato |
| Kesh/worker va offline browser | O'TDI | Flutter worker va eski cache nomlari olib tashlandi; user cache va unrelated worker saqlandi; 320×568 da offline kurs navigatsiyasi o'tdi |
| Yangilik va tashqi rasm | O'TDI | Read-only GET `/v1/news`: 200, 18 item; 4 Telegram havolasi 200; bitta tashqi rasm 206 `image/jpeg` |
| CV PDF eksport | O'TDI | 10 xil PDF shablon, uzun o'zbekcha lotin/kirill matni testda yaratildi; backend PDF `no-store` va vaqtinchalik URL testi o'tdi |
| Android debug build | O'TDI | `flutter build apk --debug --dart-define=USTOZ_VARIANT=store --dart-define-from-file=config/release.public.json`; bu release imzosi emas |
| Yangi imzolangan Android APK/AAB | O'TMADI | Signing properties/application ID yo'q; release build skripti ataylab to'xtadi |
| Android UI/login haqiqiy tekshiruvi | TEKSHIRILMADI | Emulator System UI ANR; app Activity resumed, ammo splash ekrani qolgan; haqiqiy telefon yo'q |
| iOS build/login | O'TMADI | Xcode yo'q; Apple kirishi va Sign in with Apple yo'q, Google iOS client ID bo'sh |
| Haqiqiy provider login/cancel/logout/session expiry | TEKSHIRILMADI | Haqiqiy qurilma va Google hisob mavjud emas; sessiya expiry regressiyasi avtomatlashtirilgan testda tekshirildi |
| Ikki haqiqiy akkauntli chat/report/block/admin | TEKSHIRILMADI | Lokal backend fixture testlari o'tdi, haqiqiy akkauntlar bilan bajarilmadi |
| Hisoblarni bog'lash: tasdiq/conflict/data isolation | TEKSHIRILMADI | Providerlararo haqiqiy interaktiv oqim va ikki hisob yo'q |
| Barcha modul progressi qurilmalararo sync | O'TMADI | Notiqlik, Abituriyent va Journey omborlari account cloud snapshot'ida yo'q; ikki qurilma sinovi ham bajarilmadi |
| CV'ni qurilmada PDF ulashish/yuklash | TEKSHIRILMADI | Test PDF'lar yaratildi; telefon/iOS share sheet sinovi yo'q |
| Katta shrift va klaviatura | TEKSHIRILMADI | Modul widget testlari kichik oynada ishladi; haqiqiy qurilma font scaling/IME tekshirilmagan |
| Production deploy yoki ma'lumot o'zgarishi | BAJARILMADI | Faqat yangiliklar uchun read-only GET; deploy, bot va Neon yozuvi yo'q |

## Android emulyator diagnostikasi

Emulyator Activity ro'yxatida `uz.ustozjurnalist.app/com.example.ustoz_jurnalist.MainActivity` resumed bo'lgan, app jarayoni tirik qolgan va `mCurrentFocus` `Application Not Responding: com.android.systemui` bo'lgan. Splash oynasi `startingWindow` bo'lib qolgan; `dumpsys window`, logcat dump va keyingi screencap emulator javobsizligi sabab timeout bo'ldi. Dalil [screenshots/android-systemui-anr.png](./screenshots/android-systemui-anr.png). Bu Android System UI ANR borligini tasdiqlaydi, ammo Flutter birinchi frame chiqmagani sababli alohida app startup muammosini istisno qilmaydi. Login/klaviatura/UI sinovi o'tgan deb hisoblanmaydi.

## Qurilish izohi

`python3 scripts/build_product.py android-apk` quyidagicha to'xtadi: `External USTOZ_SIGNING_PROPERTIES and USTOZ_APPLICATION_ID required; never place keys in artifacts`. Berilgan nomzod ZIP'dagi APK/AAB tuzatilgan commitdan emas; yangi imzolangan binar deb ko'rsatilmaydi va yakuniy ZIP'da yo'q.
