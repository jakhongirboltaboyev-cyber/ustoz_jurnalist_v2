# Ustoz jurnalist — yakuniy talablar bo‘yicha ish, 2026-11-07

Bu paket yangi ishlab chiqish nomzodi. App Store/Play tasdig‘i yoki barcha platformalarda tayyorlik kafolati emas.

## Manba va mavjud ishlarning saqlanishi
- Original loyiha: /Users/macbookpro/Documents/ustoz_jurnalist_v2, 291c528. Ustiga yozilmadi.
- Yangiroq mavjud ish: cb0ba8d6973574ddb519566df9da56695d27cd3e.
- Ish shu yangiroq Git nusxasidan feat/final-product-variants-20261107 branch’ida bajarildi.
- Boshlang‘ich ZIP ochilib START_HERE_UZ.md, CODEX_FINAL_PROMPT_UZ.md, ACCEPTANCE_UZ.md, STORE_READINESS_UZ.md o‘qildi. sources/ o‘zgartirilmadi.
- Production Neon, Render, bot va lokal serverga yozish yoki deploy bajarilmadi.

## Amalga oshirilgan ishlar
1. USTOZ_VARIANT=miniapp yoki store: ekran eni/platformaga tayanmaydigan ikki variant.
2. Mini App: faqat Ustaxona/Kurslar; Tahlilchi, O‘girish va Suflyor. CV qayta joylashtirilmadi. Kirish/maxfiylik/o‘chirish xizmat oynasi orqali.
3. Umumiy openPage cheklovi compile-safe Dart type tekshiruvida; minifikatsiyalanadigan class nomiga tayanmaydi. Eski nomli/deep linklar ruxsatsiz sahifani ochmaydi. Backend API global o‘chirilmagan; mavjud sessiya/rol nazorati saqlangan. Variant klient UI siyosati, serverdagi admin huquqi emas.
4. Store: introdan keyin login; haqiqiy sessiya holatida to‘liq ilova. 5.1.1(v) ziddiyatini kamaytirish uchun foydalanuvchining aniq tanlovi bilan faqat akkauntsiz til vositalari/darslar ochiladi. Bu chat yoki serverga yozish huquqini bermaydi.
5. Offline Flutter intro 950ms, reduced-motion’da animatsiyasiz; internet/shriftni kutmaydi, replay/placeholder yo‘q. Original SVG geometriyasi saqlangan.
6. Android launcher/adaptive/v31 light-dark splash, iOS AppIcon/LaunchImage va PWA ikonkalariga shaxsiy logo. 1024 PNG vektor geometriyadan yangi render qilindi, 512 PNG kattalashtirilmadi.
7. Qo‘lda Google ID token/Telegram init_data kiritish oynalari olib tashlandi. Serverdagi mavjud login, HMAC, sessiya, hisob bog‘lash va rol tekshiruvlari saqlandi. Sessiya rad etilsa autentifikatsiya holati bekor bo‘ladi; lokal qoralama/progress o‘chmaydi.
8. Chat: xabar pufaklari, muallif/vaqt, klaviatura ustidagi yozish maydoni, eski xabarlarni before cursor bilan yuklash, 200 xabarlik RAM chegarasi, tasdiqlanmaguncha o‘zgarmaydigan retry ID. Yangi xabarda yuqorini o‘qiyotgan foydalanuvchini pastga majburan sakratmaydi. Shikoyat/blok/moderator o‘chirishi saqlandi. Fon/tab yopiqda polling qilinmaydi.
9. Filtr registr, tinish belgilari, zero-width bilan oddiy chetlab o‘tishni tekshiradi. Bu ko‘p tilli mukammal toksiklik filtri emas; faol inson moderatsiyasi shart.
10. Tayyor bo‘lmagan ildiz kurs kartalari nashr katalogidan chiqarildi, mavjud darslar, ID va eski progress o‘chirilmagan. Mualliflik Maqola/Reportaj/Notiqlik/Abituriyent saqlangan.
11. CV 3 bosqich/10 PDF shablon, haqiqiy yangiliklar va til yadrosi yangiroq boshlang‘ich versiyadan saqlandi. Matn.uz API qo‘shilmadi.

## Yig‘ish (ishlab chiquvchi uchun)
- Mini App: python3 scripts/build_product.py miniapp
- Android APK/AAB: tashqaridagi USTOZ_SIGNING_PROPERTIES va USTOZ_APPLICATION_ID=uz.ustozjurnalist.app muhit qiymatlari bilan scripts/build_product.py android-apk yoki android-aab.
- iOS: Xcode, tegishli Apple hisoblari va Google iOS sozlamalari tayyor bo‘lgach scripts/build_product.py ios. Bu no-codesign loyiha build’i; imzolangan IPA degani emas.
- config/release.public.json faqat ommaviy qiymatlar uchun. Sirlar ZIP yoki Dart define fayliga kiritilmasin.
- Dockerfile Mini App variantini aniq tanlaydi. Hozirgi jonli serverga avtomatik yuborilmadi.

## Haqiqiy cheklovlar
- Real telefon ulanmagan, emulyator qurilmasi ham topilmadi. Android launcher va loginning qurilmadagi sinovi bajarilmadi.
- Xcode yo‘q (faqat Command Line Tools). iOS archive/IPA, iPhone/TestFlight sinovi bajarilmadi.
- Google release OAuth package+SHA sertifikatining haqiqiy login sinovi bajarilmadi; Google iOS client ID bo‘sh.
- Sign in with Apple to‘liq amalga oshirilmagan. Apple Developer sozlamalari va 4.8 ga mos kirish usuli hal etilmaguncha iOS store-ready emas.
- Telegram konteyneridagi haqiqiy login va ikki haqiqiy akkauntli chat sinovi bajarilmadi. Lokal fixture testlari haqiqiy login isboti emas.
- Mini App sessiyasi xavfsizlik sabab memory-only: qayta ochishda yangi Telegram initData almashinuvi uchun kirish talab qilinishi mumkin; bu saqlangan lokal darslarni o‘chirmaydi.
- Chatdagi moderator aloqa tugmasi mavjud botni ochadi. Egasi bot orqali murojaatlarga javob berish tartibini tashkil qilgani tekshirilmadi; ishlab chiqarish moderatsiyasi uchun ochiq band.
- Reytingning serverda tasdiqlangan hisoblash/nashr siyosati yo‘q; soxta reyting qaytarilmadi.
- Alohida Notiqlik/Abituriyent/Journey omborlarining barchasini cloud snapshot bilan birlashtirish ushbu ishda qilinmadi. Qurilmalararo barcha qoralama/audio sinxronlash tayyor deb e’lon qilinmaydi.
- Render Free doimiy tez uyg‘oq xizmat emas; sovuq start bo‘lishi mumkin.

## Rasmiy tekshiruvlar
2026-11-07 kuni tekshirildi:
- https://developer.apple.com/app-store/review/guidelines/ — 1.2, 4.8, 5.1.1(v). Login birinchi ko‘rsatiladi, akkauntsiz asosiy offline vositalar uchun cheklangan yo‘l bor. Apple tasdig‘i kafolatlanmaydi.
- https://developer.apple.com/documentation/xcode/configuring-your-app-icon — 1024×1024 asset catalog; https://developer.apple.com/design/human-interface-guidelines/app-icons — ikonka geometriyasi/o‘lchami; asset catalog’dagi 1024 ikonka tayyor. Yakuniy Xcode/Apple validation hali bajarilmagan.
- https://support.google.com/googleplay/android-developer/answer/13327111 — ilova ichida va tashqi vebda hisob o‘chirish yo‘li, Data Safety talab etiladi. Mavjud /privacy.html va o‘chirish API saqlandi; Play Console topshirig‘i tasdiqlanmagan.
Apple a’zoligi, SDK/lug‘at litsenziyasi va review tasdig‘i uchta alohida masala. Shrift va lug‘atning mavjud litsenziya/provenance fayllari saqlandi. Berilgan logo egaligi tashqi reyestr bilan tekshirilmagan.

## Keyingi nashr
Avval qo‘shimcha real qurilma/login/chat tekshiruvlari va ochiq do‘kon bandlari bajarilsin. Keyin aynan Mini App variantiga tegishli commit uchun production deploy tasdiqlansin. Neon sxemasiga bu o‘zgarishlar yangi migratsiya talab qilmaydi: faqat existing chat SELECT pagination’i kengaydi. Mavjud superadmin huquqi qayta berilmadi yoki o‘zgartirilmadi.

Qo‘shimcha ochiq bandlar: iOS project bundle identifier hali template qiymatda; Xcode/Apple profiliga mos yakuniy ID va capabilities tekshiruvi kerak. Google↔Telegram hisoblarini turli platformalarda tokensiz interaktiv bog‘lash oqimi to‘liq tasdiqlanmagan; texnik token kiritish oynasi qaytarilmadi. Bu holatlar tayyor autentifikatsiya sifatida ko‘rsatilmaydi.
