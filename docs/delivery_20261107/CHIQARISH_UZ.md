# Yakuniy manba va chiqarish

Ishlatiladigan yagona manba: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Branch: `release/final-consolidated-20261107`.
Ilova kodi commit: `e9379df5baf0dab27fc6ba46c8a134b3b3429d90`.
Render’ning mavjud deployment branch’i: `feat/home-feed-promo-20261104`; aynan shu kodga fast-forward qilindi. Force push ishlatilmadi.

Maxfiy tekshirilgan zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/final_consolidation_20261107_193859`. Uch tar arxivi fayl hashlariga va uch Git bundle alohida restore clone orqali tekshirilgan. Bu zaxirani ommaviy ulashmang: u shaxsiy konfiguratsiyalarni saqlashi mumkin. Yakuniy tarqatiladigan ZIP bundan alohida va sirlarsiz.

Neon zaxira branch’i: `backup-before-final-delivery-20261107`, ready, alohida ishlayotgan compute yaratilmagan. Production boshlang‘ich holati: `0004_community`, 16 jadval, 1 foydalanuvchi. Yangi ixtiyoriy Apple migratsiyasi `0005_apple_credentials` izolyatsiyalangan PostgreSQL’da tekshirilgan; production’da Apple yoqilmaguncha talab qilinmaydi. Bu sessiyada Neon zaxirasini alohida restore qilish takroran bajarilmadi; lokal Git/arxiv tiklanishi va izolyatsiyalangan migratsiya tekshiruvini Neon restore sinovi deb hisoblamang.

Android: original `android/key.properties` va mavjud imzolash kaliti ishlatildi; kalit nusxalanmadi. Paket `uz.ustozjurnalist.app`, versiya `1.2.0+3`. APK/AAB yig‘ilishi qurilmada provider login ishlashining isboti emas.

iOS: faol Xcode `/Users/macbookpro/Downloads/Xcode.app/Contents/Developer`, Xcode 26.3. iOS 26.3 runtime o‘rnatilgan. Simulator build mavjud. Haqiqiy qurilmaga imzolash uchun Xcode → Settings → Accounts’da Apple ID, tegishli Developer Team va provisioning kerak. Apple Sign in capability va server kalitlari xavfsiz secret storage’da sozlanishi, iOS Google OAuth client ID ham tasdiqlanishi kerak. Sirlarni chat yoki Git’ga yozmang. Hozir Apple provider default o‘chiq.

Do‘konga ommaviy nashr qilinmadi. Talablar: [Apple App Review](https://developer.apple.com/app-store/review/guidelines/), [Apple hisobni o‘chirish](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple), [Google Play hisobni o‘chirish](https://support.google.com/googleplay/android-developer/answer/13327111). Ommaviy nashrdan oldin ishlaydigan tashqi deletion-request yo‘li va haqiqiy moderator aloqa/ish tartibi tasdiqlansin; kanal havolasi shaxsiy deletion-request formasi o‘rnini bosmaydi. Store tasdig‘i kafolatlanmaydi.

Foydalanuvchi telefoni yo‘qligi va Apple hisobi qo‘shilmagani sabab fizik login, ikki haqiqiy hisobli chat, mobil PDF ulashish va Apple provisioning yakuniy tekshiruvlari bajarilmadi. Ular avtomatik testlar bilan tenglashtirilmagan.

Eski deployment va review ish nusxalari zaxira katalogidagi `archived_deployment_clone` va `archived_review` manzillariga ko‘chirildi. Git worktree bog‘lanishlari repair va fsck orqali tekshirildi; ular faol loyiha sifatida ishlatilmasin. Barcha eski branch commitlari canonical repo refs/archive/final-consolidation ostida ham saqlandi.
