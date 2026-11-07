# Dastlabki iOS tekshiruvi — 2026-11-08

Bazaviy branch: release/final-consolidated-20261107, commit e9379df. O‘zgartirilgan tracked fayllar yo‘q edi; oldingi untracked hisobotlar va IDE sozlamalari saqlandi. IOS manbasi va lockfile/configuration zaxirasi hash bilan tekshirildi.

- Flutter 3.47.2 / Dart 3.13.2, faol Xcode 26.3 (17C529), SDK iOS/Simulator 26.2. Bazaviy imzolashsiz ARM64 Release build muvaffaqiyatli: 55.5 MB, 186.4 s. Demak boshlang‘ich holatda native Release kompilyatsiya xatosi aniqlanmadi.
- Xcode Release settings: Bundle ID uz.ustozjurnalist.app, minimum 15.0, version 1.2.0, build 3. Team bo‘sh — foydalanuvchi kutayotgan holat. Team yoki signing sertifikati tanlanmadi.
- Barcha joriy native pluginlar Swift Package Manager orqali bog‘langan; project Podfile’ga tayanmaydi. CocoaPods doctor ogohlantirishi bor, ammo build o‘tganligi sabab CocoaPods o‘rnatilmadi.
- Haqiqiy muammo: app o‘zining privacy manifestiga ega emas. SDK manifestlari mavjud, lekin appning hisob/sinxronlash/chat ma’lumotlari uchun app deklaratsiyasi resurslarda yo‘q.
- Haqiqiy tayyorgarlik kamchiligi: workspace va project Swift Package.resolved fayllari diskda mavjud va bir xil, ammo Git’da kuzatilmagan. Transitiv Google SDK versiyalarini tiklash uchun saqlanadi.
- iOS Google client ID bo‘sh, callback URL scheme mavjud emas; kirish UI’da yashirilgan. Client ID ixtiro qilinmaydi. Haqiqiy public ID keyin berilganda URL callback va Dart ID birga sozlanishi uchun tekshiriladigan yordamchi tayyorlanadi.
- Sign in with Apple Dart/native/server kodi va entitlement mavjud, ammo flag o‘chiq. Haqiqiy Team, capability, provider kalitlari va keyingi server tayyorgarligisiz login sinovi bajarilmaydi.
- Icon katalogidagi barcha kerakli PNG o‘lchamlari to‘g‘ri, 1024x1024 icon RGB, alpha kanali yo‘q. LaunchScreen asl logotipli PNG va oq fonni ishlatadi. Dizayn almashtirilmaydi.
- Mikrofon purpose matni o‘zbekcha va ixtiyoriy lokal yozuvni tushuntiradi. ATS istisnosi yoki arbitrary-loads ruxsati yo‘q. Kamera, GPS va foto kutubxonasi ruxsatlari so‘ralmaydi. Fayllar UIDocumentPicker orqali alohida eksport qilinadi; barcha Documents’ni ochib beradigan File Sharing yoqilmaydi.
- Lokal bildirishnomalar faqat foydalanuvchi so‘raganda ruxsat so‘raydi; APNs yoki fon audio rejimi bu oqim uchun talab qilinmaydi.

Hech qanday Google/Apple haqiqiy login sinovi ushbu dastlabki auditda bajarilmadi.

- Compiler dalili: AppDelegate’da protokolga keraksiz shartli cast warningi chiqdi; self to‘g‘ridan-to‘g‘ri tayinlandi.
- Google xatolarining 3 matni iOS’da ham Android SHA/Google Play ko‘rsatmasini berardi. Faqat iOS uchun tegishli sozlama izohi ajratildi; Android matnlari saqlandi.
