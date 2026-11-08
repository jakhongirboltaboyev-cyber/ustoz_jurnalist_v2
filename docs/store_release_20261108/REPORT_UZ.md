# Ustoz jurnalist — 1.2.0+4 reliz tekshiruvi

Sana: 2026-11-08
Manba branch: `feat/ios-preflight-20261108`
Kod build commiti: `81ac643`
Tekshirilgan reliz asosi: `e9379df` va undan keyingi iOS preflight commitlari
Paket ID: `uz.ustozjurnalist.app`

## Qisqa xulosa

Reliz uchun Android APK va AAB muvaffaqiyatli yig‘ildi. APK mavjud Android imzolash sertifikati bilan imzolangan; sertifikat avvalgi `1.2.0+3` APK bilan bir xil. iOS Simulator uchun `store` variantidagi build yig‘ildi, iPhone 17 Pro Max va iPad A16 Simulator’larda ochildi. Simulatorlar login ekrani o‘rniga akkaunt sozlanmaganini bildiruvchi xavfsiz kirish sahifasini ko‘rsatdi.

Platforma varianti xato tanlanmagan: iOS build konfiguratsiyasida `USTOZ_VARIANT=store`, ilovada esa standart qiymat ham `store`. To‘liq `AppShell` haqiqiy, bog‘langan akkaunt talab qiladi. iOS Google client ID bo‘sh, Apple login o‘chiq; shu sabab yangi qurilmada akkauntga kirish sozlanmagan. Mehmon oqimi alohida ravishda ikki bo‘limli `LimitedShell`ni ochadi. Mehmonni to‘liq ilova qilib ko‘rsatish yoki soxta akkaunt qo‘shish xavfsiz emas, shuning uchun bunday o‘zgarish qilinmadi.

### Sababni tekshirish

- `ios/Flutter/Generated.xcconfig` dagi define `store`; buildlarda ham `USTOZ_VARIANT=store` aniq berildi.
- `lib/product/config.dart` Mini App’ni faqat `USTOZ_VARIANT=miniapp` bilan tanlaydi; browser/telefon aniqlash yoki remote config qisqartirilgan variantni tanlamaydi.
- `lib/main.dart` store rejimida tizimga kirmagan yoki bog‘lanmagan akkauntni kirish sahifasida ushlab turadi. Mehmon sifatida davom etish `LimitedShell`ni ochadi; to‘liq `AppShell` esa tasdiqlangan akkaunt holatini talab qiladi.
- Simulator’da chiqqan “hisobga kirish hali sozlanmagan” xabari iOS provider konfiguratsiyasi bo‘shligini tasdiqladi. Bu build variantini `miniapp` qilib yuborilganini anglatmaydi.

## O‘zgartirish

- `pubspec.yaml`: `1.2.0+3` → `1.2.0+4`. Bu yangi Android versionCode va iOS build raqami uchun.
- Platforma, autentifikatsiya, Mini App, backend yoki production sozlamalariga kod o‘zgarishi kiritilmadi.
- iOS signing identity: 0 ta yaroqli sertifikat; Team tanlanmagan. Simulator build do‘konga topshiriladigan IPA/archive emas.

## Sinov natijalari

| Tekshiruv | Holat | Dalil / izoh |
|---|---|---|
| `flutter analyze` | O‘TDI | Xato topilmadi. |
| Flutter test to‘plami | O‘TDI | 399 test o‘tdi. |
| Mini App variant testi | O‘TDI | `USTOZ_VARIANT=miniapp` bilan 8 test o‘tdi; ikki yo‘nalish va eski CV marshrutining rad etilishi tekshirildi. |
| Backend/skript testlari | O‘TDI | 203 test, 7 subtest o‘tdi; 4 test skip qilindi. Bitta mavjud Starlette/httpx deprecation ogohlantirishi chiqdi. |
| Android release APK | O‘TDI | `flutter build apk --release`; 96,793,725 bayt; APK imzosi tekshirildi. |
| Android release AAB | O‘TDI | `flutter build appbundle --release`; 93,082,996 bayt; JAR imzosi tekshirildi. |
| Android package va versiya | O‘TDI | APK: `uz.ustozjurnalist.app`, `1.2.0`, versionCode `4`. |
| Android signing continuity | O‘TDI | Yangi APK sertifikat SHA-256 fingerprinti oldingi Desktop APK bilan bir xil. |
| iOS Simulator build | O‘TDI | `store`, `1.2.0`, build `4`; Simulator uchun, Team/distribution imzosiz development build. |
| iPhone 17 Pro Max cold start | O‘TDI | Logo ko‘rindi, keyin akkaunt sozlanmagan sahifasi ochildi. Login yoki to‘liq navigatsiya tekshirilmagan. |
| iPad A16 cold start | O‘TDI | Akkaunt sozlanmagan sahifasi ochildi; ko‘rinadigan matnlar ekranga sig‘di. Login yoki to‘liq navigatsiya tekshirilmagan. |
| To‘liq store navigatsiyasi | TEKSHIRILMADI | Haqiqiy, tizimga kirgan va bog‘langan akkaunt yo‘q; simulator build fixture’i haqiqiy login o‘rnini bosa olmaydi. |
| Haqiqiy Android/Google login, bekor qilish, chiqish va sessiya tiklash | SINOVDAN O‘TMAGAN | Fizik Android qurilma va haqiqiy sinov akkaunti mavjud emas. |
| iOS Google/Apple login va sessiya | SINOVDAN O‘TMAGAN | `GOOGLE_IOS_CLIENT_ID` bo‘sh, `APPLE_LOGIN_ENABLED=false`; haqiqiy provider sozlamasi berilmagan. |
| Fizik iPhone/iPad sinovi | SINOVDAN O‘TMAGAN | Fizik qurilma ulanmagan. |
| Ikki akkauntli chat, shikoyat, bloklash va admin moderatsiyasi | SINOVDAN O‘TMAGAN | Ikki haqiqiy akkaunt va admin sinovi bajarilmadi. |
| Hisoblarni bog‘lash, konflikt va ma’lumot ajralishi | TEKSHIRILMADI | Haqiqiy hisoblar bilan tekshirilmadi. |
| Barcha modul progressini qurilmalararo sinxronlash | TEKSHIRILMADI | Ikki haqiqiy qurilma/akkaunt mavjud emas. |
| CV, 10 shablon, haqiqiy PDF saqlash/ulashish | TEKSHIRILMADI | Real qurilmada eksport sinovi bajarilmadi. |
| Media havolalari, rasmlar va vaqtinchalik kesh | TEKSHIRILMADI | Admin akkaunti va live media oqimi bilan sinov bo‘lmadi. |
| Android emulator app sinovi | SINOVDAN O‘TMAGAN | Mavjud AVD Android boot animatsiyasida qoldi; `SystemUIService` uchun timeout va ANR qayd etildi. Ilova ochilmadi. Yangi AVD ham bootni yakunlamadi. |
| Emulatordagi muammo ilovadanmi? | O‘TDI — tizim muammosi | ANR ilova ishga tushishidan oldin `com.android.systemui` servisida qayd etildi. Bu APK crash dalili emas. |
| Live Mini App regression | TEKSHIRILMADI | Live bot/app’ga tegilmadi va deploy qilinmadi; kod darajasidagi variant testlari o‘tdi. |
| iOS do‘kon archive/IPA | SINOVDAN O‘TMAGAN | Apple signing identity va Team yo‘q. |
| Tashqi hisob o‘chirish sahifasi | O‘TMADI | Live `/delete-account.html` manzili HTTP 404 qaytardi; hech qanday production deploy qilinmadi. |

Testlar davomida olingan ekranlar:

- [iPhone 17 Pro Max — ilk splash](./screenshots/iphone17-first-launch-splash.png)
- [iPhone 17 Pro Max — akkaunt sozlanmagan](./screenshots/iphone17-account-setup.png)
- [iPad A16 — akkaunt sozlanmagan](./screenshots/ipad-a16-account-setup.png)
- [Android API 36 — appdan oldingi tizim boot ekrani](./screenshots/android-api36-system-boot.png)
- [Yangi Android AVD — boot tugamagan ekran](./screenshots/android-fresh-avd-boot.png)

Android AVD logida `Timeout executing service: ... com.android.systemui/.SystemUIService` va SystemUI uchun stack yig‘ish qayd etildi. Shu paytda app jarayoni ishga tushmagan; AVD’dagi mavjud ma’lumot o‘chirilmagan va mavjud app yangilanmagan.

## Mini App va reliz xavfsizligi

`e9379df` bazasidan keyingi o‘zgarishlarda Mini App/web/backend manbalari o‘zgarmagan. Mini App qisqa variant faqat aniq `USTOZ_VARIANT=miniapp` bilan tanlanadi; Android/iOS reliz buildlari `store` bilan yig‘ildi. Live Mini App, bot, server va Neon bazasiga yozuv yoki deploy qilinmadi.

ZIP’ga imzolash kaliti, `key.properties`, Apple sertifikati yoki maxfiy konfiguratsiya qo‘shilmaydi. AAB/APK do‘kon konsoliga yuklanmadi.

## Do‘kon talablari — rasmiy manbalar

- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/): 1.2-band UGC uchun nomaqbul materialni filtrlash, shikoyatga vaqtida javob berish, foydalanuvchini bloklash va e’lon qilingan aloqa ma’lumotini talab qiladi. 2.1-band hisobga bog‘liq funksiyalarni ko‘rib chiqish uchun faol demo hisob yoki to‘liq ishlaydigan demo rejimini so‘raydi. Haqiqiy provider sozlamasi va Review akkaunti yo‘qligi sabab bu talablar amalda tasdiqlanmadi.
- [Google Play account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en): ilovada hisobni o‘chirish yo‘li bilan birga ilovadan tashqarida ishlaydigan, hisob va ma’lumotlarni o‘chirish so‘rovini yuborishga imkon beradigan veb-resurs hamda Play Console’dagi Data Safety javoblari kerak. Jonli `/delete-account.html` 404 qaytargani uchun bu talab hozircha bajarilgan deb bo‘lmaydi.

## Nashrdan oldin talab qilinadigan amallar

1. iOS uchun Google OAuth client ID va Apple sign-in/provider sozlamalarini loyiha egasi tasdiqlashi, so‘ng haqiqiy iOS akkaunt bilan tekshirish.
2. Fizik Android/iPhone/iPad, ikkita haqiqiy akkaunt va administrator sinovi bilan yuqoridagi belgilangan oqimlarni bajarish.
3. Apple Developer Team va distribution certificate/provisioning profilini ulash; so‘ng imzolangan archive/IPA yig‘ish.
4. Hisobni o‘chirish uchun tasdiqlangan veb-manzil/ishlovchi endpoint va mas’ul aloqa kanalini berish. Hozirgi 404 sahifani o‘zboshimchalik bilan soxta contact bilan almashtirish mumkin emas.
5. Google Play Console va App Store Connect’da `versionCode/build number 4` hali ishlatilmaganini hamda Data Safety/maxfiylik ma’lumotlarini tasdiqlash.

Bu cheklovlar hal bo‘lmaguncha “barcha platformada to‘liq tekshirildi” yoki “do‘konga tayyor” degan xulosa berilmaydi.
