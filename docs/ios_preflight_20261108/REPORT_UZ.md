# Ustoz jurnalist — iOS nashrdan oldingi tayyorgarlik

2026-11-08. Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Bazaviy release: `release/final-consolidated-20261107` / `e9379df5baf0dab27fc6ba46c8a134b3b3429d90`.
Ish branch’i: `feat/ios-preflight-20261108`. Yakuniy commit — ushbu hisobotni o‘z ichiga olgan lokal commit (Git log orqali olinadi); push/nashr bajarilmagan.

**Natija:** akkauntga bog‘liq bo‘lmagan tekshirilgan build va konfiguratsiya muammolari bartaraf etildi. Simulator va unsigned ARM64 Release yig‘ilishi o‘tdi. Bu App Store yoki haqiqiy provider login tasdig‘i emas. Apple Developer/Team hali ulanmagan; ularga tegishli ishlar ataylab bajarilmagan.

## Dastlabki muammolar va tuzatishlar

- App uchun root Privacy Manifest yo‘q edi. Amaldagi hisob/sinxronlash/chat ma’lumotlari va required-reason API’lar manbaga mos deklaratsiya qilinib, Runner Resources’ga ulandi. Yakuniy Release’da source bilan hash mos, jami 21 ta app/SDK/engine manifesti bor. Tafsilot: `PRIVACY_REVIEW_UZ.md`, `SDK_PRIVACY_INVENTORY.json`.
- Ikkala SwiftPM `Package.resolved` mavjud, bir xil, lekin Git’da kuzatilmagan edi. Versiyalarni yangilamasdan joriy aniq pinlar commitga kiritildi.
- AppDelegate protokoliga keraksiz conditional cast compiler warning berdi; to‘g‘ridan-to‘g‘ri `self` tayinlandi.
- Google xatosining uchta izohi iOS’da ham Android SHA/Google Play haqida edi. Faqat iOS uchun to‘g‘ri ko‘rsatma berildi; Android tarmog‘i o‘zgarmadi.
- Google iOS client ID va reverse callback hali yo‘q. Uydirma ID kiritilmadi, login o‘chiqligicha. Haqiqiy public ID tayyor bo‘lganda callback va Dart define’larni moslaydigan read-only/default yordamchi va 4 ta unit testi qo‘shildi. Optional xcconfig include bo‘sh holatda hech narsani o‘zgartirmaydi; yordamchi `--apply` bilan hozir ishga tushirilmagan.
- Bo‘sh RunnerTests o‘rniga 5 ta native konfiguratsiya testi, alohida izolatsiyalangan iOS native/offline integratsiya ssenariysi qo‘shildi.

Boshlang‘ich Release build ham o‘tgan edi: mavjud bo‘lmagan kompilyatsiya xatosi «tuzatildi» deb yozilmaydi. Dastlabki batafsil dalil: `INITIAL_FINDINGS_UZ.md`.

## Muhit va saqlangan sozlamalar

Flutter 3.47.2 / Dart 3.13.2; Xcode 26.3 (17C529); iOS va Simulator SDK 26.2; sinov runtime iOS 26.3.1. Xcode global manzili bu bosqichda o‘zgartirilmadi. Native bog‘liqliklar SwiftPM orqali tiklandi. CocoaPods o‘rnatilmagan, ammo joriy loyiha SPM bilan yig‘iladi; faqat doctor warningi sabab Pods o‘rnatilmadi.

Bundle ID `uz.ustozjurnalist.app`, nom `Ustoz jurnalist`, minimum iOS `15.0`, version `1.2.0`, build `3` o‘zgarmadi. ARM64 binary `LC_BUILD_VERSION` ham minos 15.0 / sdk 26.2 ekanini ko‘rsatdi. Team bo‘sh; sertifikat yoki provisioning yaratilmadi. Ikonkalar asl RGB/alpha yo‘q va kerakli o‘lchamlarda; oq Launch Screen asl logotip bilan ochildi.

Mikrofon purpose matni saqlangan. Kamera/GPS/foto kutubxonasi uchun ishlatilmaydigan ruxsatlar qo‘shilmadi. ATS istisnolari yo‘q, native release HTTPS/OS sertifikat tekshiruvini saqlaydi. Fayl eksporti alohida UIDocumentPicker orqali; barcha private Documents’ni ochuvchi File Sharing yoqilmadi. Bildirishnoma roziligi faqat foydalanuvchi tanlovi bilan so‘raladi.

## Yangi bajarilgan sinovlar

| Tekshiruv | Haqiqiy natija |
|---|---|
| `flutter analyze` | No issues found; yakuniy test fayllari bilan qayta o‘tdi |
| Flutter avtomatlashtirilgan testlari | 399 o‘tdi |
| Python konfiguratsiya/script testlari | 15 o‘tdi, shundan yangi OAuth testi 4 ta |
| iOS Simulator Debug build, lib/main.dart | Muvaffaqiyatli |
| iOS native/offline integration | 5 o‘tdi; oxirgi sinov Files/share oynalari bilan interaktiv |
| Runner XCTest | 5/5 o‘tdi, 0 failed, 0 skipped |
| Device Release, generic iOS, signing o‘chiq | Muvaffaqiyatli; xcresult 0 error, 0 warning, 0 analyzer warning |
| Yakuniy manifest/plist/ARM64 tekshiruvi | Bundle/minimum/version va root privacy hash mos |

`TEST_RESULTS.json` va `evidence/` yangi sinov natijalarini saqlaydi. Final XCTest vaqtida BUILD_DIR almashishi eski Swift module cache yo‘llari haqida warning chiqardi; AppIntents yo‘qligi uchun metadata extraction skip diagnostikasi ham kuzatildi. Bular build/testni to‘xtatmadi. AppDelegate cast warningi tuzatildi; yakuniy device Release xcresult’da warning yo‘q.

Native sinovlar: haqiqiy Keychain write/read/delete (faqat noyob test kaliti); Unicode faylni qayta o‘qish; real bundled shrift bilan CV PDF yaratish; bildirishnoma pluginini ruxsat so‘ramasdan initialize/status; AAC encoder capability; `kitb → kitob` imlo varianti; `Ўзбекистон, шаҳар! → Özbekiston, şahar!`; Suflyorning to‘rt yo‘nalishi, real scroll delta, pauza, wakelock; kurslar/Notiqlik/Reportyorlik navigatsiyasi va orqaga qaytish.

PDF Files orqali haqiqatda saqlandi: 18 030 bayt, `%PDF-` signature, sintetik shaxsiy bo‘lmagan sinov CV (`evidence/ios-native-exported-test.pdf`). Keyingi yakuniy takroriy sinovda Cancel oqimi tekshirildi. SharePlus native sheet ochilib yopildi; hech kimga yuborilmadi. Printing.sharePdf’ning tashqi ilovadagi yakuniy oqimi sinovdan o‘tmadi. Test harness screenshotlari ilova test-runner tomonidan tozalanganda saqlanmay qoldi; ular mavjud deb ko‘rsatilmaydi. Alohida OS skrinshotlari mavjud.

## Simulator va skrinshotlar

Yangi alohida iPhone 17 Pro Max Simulator ishlatildi; mavjud foydalanuvchi Simulator ma’lumotlari o‘chirilmagan. `lib/main.dart` odatiy ad-hoc Debug build `flutter run` bilan ochildi: sog‘lom «Mehmon rejimi», Ustaxona → Tahlilchi, Kurslar va orqaga qaytish real UI orqali ko‘rildi. To‘liq unsigned XCTest mahsulotini oddiy o‘rnatishdagi Keychain ogohlantirishi ad-hoc Flutter Debug buildda takrorlanmadi; native Keychain testi ham o‘tgan. Unsigned mahsulotni fizik qurilmaga o‘rnatish release sinovi sifatida qabul qilinmaydi.

`screenshots/iphone-ustaxona.jpg`, `iphone-kurslar.jpg`, `iphone-tahlilchi.jpg`, `iphone-main-launch.jpg` — haqiqiy 1320×2868 Simulator rasmlari. 13 dyuymli iPad Pro Simulator’da ham oddiy ilova ochilib, sog‘lom mehmon rejimi, Ustaxona va Kurslar navigatsiyasi vizual tekshirildi; `ipad-ustaxona.jpg` va `ipad-kurslar.jpg` ham mavjud. iPad’da mikrofon/share/login alohida sinovdan o‘tkazilmadi. Native Files/share dialog PNG’lari ham bor. Bular nashr qilinmagan, App Store uchun ekran nomzodlari; hisobga bog‘liq soxta profil/chat natijasi yaratilmagan.

## Qolgan tekshirilmagan ishlar

- Haqiqiy Google iOS OAuth ID, reverse callback va real hisob login/restore; haqiqiy Apple Team/capability, backend Apple tayyorgarligi va login/revocation. Hisobni o‘chirish UI/server kodi mavjud, ammo real hisob o‘chirilmagan.
- Fizik iPhone’da imzolangan ilova, haqiqiy mikrofon ruxsati/ovoz yozish/playback, bildirishnoma yetib kelishi, tashqi ilovaga fayl ulashish, ikki real hisobli Chat. AAC mavjudligi real yozuv sinovi emas. 10 daqiqalik chegara unit testlar bilan tekshiriladi, haqiqiy 10 daqiqa mikrofon yozuvi bajarilmagan.
- iOS 15 fizik runtime mavjud emas: minimum target/binary tekshirildi, real runtime sinovi 26.3.1’da. Simulator fizik iOS 15 mosligini to‘liq isbotlamaydi.
- Archive/signing va App Store SDK signature/validation; build 3 oldin yuklangan-yuklanmagani, privacy/support havolalari, huquqiy egasi, ma’lumot deklaratsiyalari, yosh/encryption javoblari hisob egasi bilan tasdiqlanishi kerak. App Store Connect’ga kirilmadi.
- Chat UGC uchun koddagi report/block/moderatsiya himoyalari bor; amaliy moderatsiya/support jarayoni va real hisobli review yo‘li nashrdan oldin tasdiqlanadi. Google login yoqilganda Apple 4.8 talabiga mos ekvivalent loginni ham real sinovdan o‘tkazish kerak.

Aniq keyingi qadamlar `PARTNER_STEPS_UZ.md`da. SDK va review rasmiy manbalari `PRIVACY_REVIEW_UZ.md`da berilgan. Texnik build tayyorligi App Store tasdig‘i yoki yuridik deklaratsiya emas.

## Saqlash va chegaralar

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/ios_preflight_20261108_020513`, fayllar SHA bilan tekshirilgan. Eski untracked hisobotlar va IDE sozlamalari commitga aralashtirilmadi. Backend, Neon, Render, Telegram/Web, Android, pubspec, public release config, Team va entitlement o‘zgarmadi. Sirlar Git’ga qo‘shilmasligi staged diff orqali tekshirildi. Hech qanday cloud deploy, push yoki nashr bajarilmadi.

«Yana bir qadam.»
