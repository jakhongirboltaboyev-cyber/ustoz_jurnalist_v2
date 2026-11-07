# iOS privacy va App Store tayyorgarligi

Tekshiruv sanasi: 2026-11-08. Bu kod/SDK asosidagi texnik inventar; App Store tasdig‘i yoki hisob egasining huquqiy deklaratsiyasi o‘rnini bosmaydi.

## Ilovaning o‘z manifesti

`ios/Runner/PrivacyInfo.xcprivacy` Runner resursiga qo‘shildi. Unda tracking o‘chiq, tracking domain ro‘yxati bo‘sh. Ma’lumot turlari Apple’ning amaldagi enum sxemasi bilan tekshirildi. Ular hisobga bog‘liq funksional ma’lumot sifatida belgilangan; lokal foydalanishning o‘zi bulutga majburiy yuklash emas.

| Deklaratsiya | Koddagi asos |
|---|---|
| Name, EmailAddress, UserID | Google/Apple hisob identifikatori, profil va hisobga tegishli snapshot |
| PhoneNumber, OtherUserContactInfo | Sinxronlashga rozilik berilgan CV telefon va portfolio/aloqa havolalari |
| CoarseLocation | Foydalanuvchi qo‘lda kiritadigan shahar; GPS ruxsati yoki GPS yig‘ish yo‘q |
| EmailsOrTextMessages | Hisobga kirgan foydalanuvchi yuboradigan haqiqiy chat xabari |
| GameplayContent | Hisobga sinxronlanadigan Fake News qarorlari/natijalari |
| OtherUserContent | CV, esse qoralamasi va ixtiyoriy modul natijalari |
| ProductInteraction | Dars progressi va Journey tavsiyasiga kerak bo‘lgan faoliyat |

Manbalar: `lib/domain/ecosystem.dart`, `lib/data/catalog.dart`, `lib/features/accounts/module_sync.dart`, `backend/app.py`, `backend/release_features.py`. Audio fayllar va ularning lokal yo‘li modul snapshot’iga qo‘shilmaydi. Lokal mikrofon yozuvi uchun `AudioData` bulutga yuboriladi deb ixtiro qilinmadi. Profil rasmi/tashqi manba va SDK faoliyatini nashr oldidan haqiqiy provider testi bilan egasi yana ko‘rib chiqadi.

Required-reason API kategoriyalari: FileTimestamp — `C617.1` (o‘z sandbox fayllari); SystemBootTime — `35F9.1` (Stopwatch orqali davomiylik/interval o‘lchash). Flutter.framework’ning o‘z manifesti ham shu ishlatiladigan kategoriyalarni o‘z ichiga oladi. SDK manifestlari olib tashlanmagan yoki app manifesti bilan almashtirilmagan.

## SDK deklaratsiyalari

Yig‘ilgan `.app` ichidagi alohida manifestlar `SDK_PRIVACY_INVENTORY.json`da ro‘yxat qilinadi. GoogleSignIn SDK manifesti appning bevosita maydonlaridan kengroq ma’lumot/analytics kategoriyalarini deklaratsiya qiladi. Faqat app manifestiga qarab «hech qanday ma’lumot yig‘ilmaydi» deyish noto‘g‘ri. Egasi haqiqiy login/server sozlamalari, SDK privacy report va amaldagi policy bilan yakuniy privacy labels’ni tasdiqlashi kerak. Native plugin va Google bog‘liqliklari Swift Package Manager orqali tiklanadi; Flutter engine rasmiy SDKdagi tayyor framework hisoblanadi. Paket versiyalari `Package.resolved` bilan saqlanadi. App Store’ning yakuniy SDK signature/validation tekshiruvi signing/account bosqichida qoladi.

## Ruxsat va transport

- Mikrofon purpose matni faqat foydalanuvchi yozishni tanlaganda lokal yozuv uchun ekanini tushuntiradi. Sinovda xonadagi ovoz yozilmaydi. iOS haqiqiy AAC/M4A formatidan foydalanadi; OGG kengaytmasi soxta qo‘yilmaydi.
- Bildirishnoma initialize bosqichida alert/badge/sound ruxsatlari so‘ralmaydi. Plugin bunday chaqiruvda `false` qaytarishi initialization xatosi emas. Keyin foydalanuvchi alohida rozilik bersa local notifications ruxsati so‘raladi. APNs capability bu lokal oqim uchun kerak emas.
- UIDocumentPicker eksporti va Share sheet alohida fayl bilan ishlaydi. Butun Documents’ni oshkor qiladigan `UIFileSharingEnabled` yoqilmadi. Kamera/Photos/GPS ishlatilmayotgani uchun ularga asossiz purpose matni va ruxsat qo‘shilmadi.
- ATS arbitrary-loads istisnolari yo‘q. Account API HTTPS talab qiladi, release’da OS sertifikat ildizlariga tayanadi; localhost sinov CA faqat debug va localhost uchun kod bilan cheklangan.

## Review uchun qolgan aniq tekshiruvlar

Loginning haqiqiy Google/Apple oqimi, Apple revocation, ikki real hisobli chat va hisobni o‘chirish fizik qurilma/account bilan keyin tekshiriladi. Chatda serverdagi boshlang‘ich kontent/spam filtri, shikoyat, blok va moderator o‘chirish kodi mavjud; inson moderatsiyasi va real support javob jarayoni egasi tomonidan tasdiqlanishi kerak. Pullik kurs/IAP ishlaydi degan tasdiq berilmadi; yangi to‘lov xizmati ulanmagan. Encryption/export-compliance javobi yoki nashriyotchi huquqiy nomi taxminan to‘ldirilmadi.

Rasmiy manbalar:

- [Apple privacy manifest](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)
- [Apple SDK talablari](https://developer.apple.com/support/third-party-SDK-requirements/)
- [App Privacy ma’lumotlari](https://developer.apple.com/app-store/app-privacy-details/)
- [App Review Guidelines — 1.2, 4.8, 5.1](https://developer.apple.com/app-store/review/guidelines/)
- [Google iOS integratsiyasi](https://developers.google.com/identity/sign-in/ios/start-integrating)
- [Flutter Swift Package Manager](https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers)
- [Apple SDK minimum talabi](https://developer.apple.com/news/upcoming-requirements/?id=04282026a): hozir Xcode 26+/iOS SDK 26+; o‘rnatilgan 26.3/26.2 shu talabni qoplaydi. Nishon minimum iOS 15.0 alohida tushuncha.
- [Screenshot o‘lchamlari](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/): yangi test iPhone Pro Max ekranlari 1320×2868 toifasiga mos. iPad 13 dyuymli haqiqiy Simulator rasmlari ham qo‘shildi. Ular nashr qilinmagan.
