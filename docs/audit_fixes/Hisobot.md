# Ustoz jurnalist — audit xatolarini tuzatish

Sana: 2026-10-23. Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Branch: `fix/audit-reliability-20261023`.

## Tuzatilgan muammolar

1. **Amallar limiti va ma’lumotlar ochilmay qolishi.** Ketma-ket tanlovlar ixcham saqlanadi; 1000 marta tanlashdan keyin ham sessiya tiklanadi. Eski v2 tarixidagi 20 tadan ortiq ruxsat etilgan amallar ham migratsiya qilinadi. Juda katta yoki buzilgan yozuv alohida saqlanadi; profil va CV bloklanmaydi. Har bir ajratilgan asl yozuv saqlanadi, takroriy tiklash oldingisini almashtirmaydi.
2. **Zaxiradan qayta tiklash.** Asosiy JSON buzilgan yoki yo‘qolgan bo‘lsa `.previous` tekshiriladi. Buzilgan asl nusxa tiklash faylida saqlanadi; sog‘lom zaxira uning bilan almashtirilmaydi. Noma’lum kelajak sxemasi eski zaxiraga yashirin almashtirilmaydi — yozish o‘chiriladi.
3. **O‘yin ballari.** Yangi qoidalarga ko‘ra jamoa g‘alabasi, to‘g‘ri xabar, shaxsiy ovoz va birlamchi tekshiruv alohida baholanadi. Noto‘g‘ri xabar 100 ball o‘rniga 60; aybsizga ovoz berish 70 ball va shaxsiy xato bilan qayd etilgan test bor. CV reytingiga o‘yin balli qo‘shilmaydi.
4. **Shaxsiy gumon xatosi.** Botlar yutgan bo‘lsa ham foydalanuvchining noto‘g‘ri ovozi yashirilmaydi.
5. **Sessiya uzilishi.** Faoliyat identifikatori lokal saqlanadi, yakunlash aynan boshlanishga bog‘lanadi; eski yozuvlar uchun moslashtirish bor. Tugallangan o‘yin statistikada tashlab ketilgan deb qolmaydi.
6. **Olti yozuv yo‘nalishi.** Kirill ↔ amaldagi lotin, kirill ↔ taklif lotini, amaldagi lotin ↔ taklif lotini. Unicode, katta-kichik harf, satrlar, tinish belgilari, URL va kod parchalarini saqlash testlari bor. Chet belgili yoki noaniq so‘zlar tekshirish uchun ajratiladi.
7. **Qayta o‘ynash roli.** Ilova qayta ochilib davom ettirilgan Troll/Tahlilchi o‘yinidan keyin ham tanlangan rol saqlanadi.

## Qo‘shimcha tuzatishlar

- Troll botga xos yagona fosh qiluvchi gap olib tashlandi. Dastlabki tahrir izi ikki ehtimoliy kirishni ko‘rsatadi; ism tartibi aralashtiriladi. Tasdiqlash uchun qo‘shimcha tekshiruv zarur. Botlar tasdiqlanmagan anonim izohni dalil deb hisoblamaydi, o‘ziga ochilgan va e’lon qilingan ma’lumotdan foydalanadi.
- O‘yin qoidalari versiyalandi. Yangi qoidalar v3, eski v2 natijalari oldingi hisob bilan saqlanadi. Rol taqsimoti, ssenariy, dalillar va natija snapshoti yoziladi; noma’lum versiya qayta hisoblab buzilmaydi.
- Hamjamiyat javoblari lokal saqlanadi va sahifadan chiqish/ilovani qayta ochishdan so‘ng tiklanadi.
- 9 modul uchun 27 ta mavzuga mos qisqa o‘quv birligi: tushuncha, misol, mustaqil mashq. Bular to‘liq professional kurs deb e’lon qilinmaydi. Yangi darslar versiyalangan ID oladi; eski o‘quv tarixi saqlanadi.
- Mavjud manbali yozuv mosliklari va 10 ta aniq morfologik misol ulandi. Tasdiqlanmagan yangi so‘zlar yasalmadi. Imlo bazasi hamon **398 shaklli cheklangan baza**; bu butun o‘zbek tilini qamragan lug‘at yoki to‘liq morfologik analizator emas.
- Lokal saqlash navbatiga o‘zgarmas snapshot beriladi.
- Tasdiqlangan til kodi, testlar va ma’lumotlar Git baseline’iga kiritildi. Copyleft va boshqa tadqiqot arxivlari o‘z litsenziyalari bilan reference sifatida saqlandi, APKga ulangan emas. Runtime assetlar faqat aniq ko‘rsatilgan fayllardan iborat.
- Testlar endi foydalanuvchining saqlangan PDFlarini qayta yozmaydi; vaqtinchalik chiqish yo‘llari Mac’ga bog‘lanmagan.
- Android release uchun debug imzo olib tashlandi. Haqiqiy `key.properties` va `USTOZ_APPLICATION_ID` bo‘lmasa release rad etiladi. Debug paket IDsi o‘zgartirilmagani uchun qurilma ma’lumotlari saqlandi.
- `tool/verify.sh` va `.github/workflows/verify.yml` tayyorlandi. Workflow rasmiy [checkout](https://github.com/actions/checkout) va [setup-java](https://github.com/actions/setup-java) amallaridan foydalanadi. Tashqi GitHub xizmatiga hech narsa yuklanmadi, remote CI ishga tushirilmadi.

## Tekshiruv dalillari

- Asosiy loyihada: **124/124 test**, `flutter analyze`: **No issues found**.
- Git indeksidagi fayllarning o‘zidan yaratilgan toza nusxada: paketlar offline keshdan olindi, **124/124 test**, analiz toza. Shaxsiy qurilma ma’lumotlari bu toza nusxa tarkibiga kiritilmagan.
- Android debug APK muvaffaqiyatli yig‘ildi va emulyatorga ma’lumotlarni o‘chirmasdan o‘rnatildi.
- Android’da yangi Troll o‘yini bosh sahifadan ochildi, sud bosqichida ilova yopilib ochildi, natija ko‘rildi va qayta o‘ynash rolni saqladi. Haqiqiy skrinshotlar `screenshots/` katalogida.
- Alohida vaqtinchalik test qurilmaning eski **10 ta SOLO** va **6 ta avvalgi natijasi**ning ballari, rollari, ovozlari va vaqtlarini solishtirdi. Profil, CV, sozlamalar, LEGO, o‘quv natijalari va reyting saqlandi. Xususiy snapshotlar Git’ga qo‘shilmadi.
- Bosh sahifa kodi, asl logo, kapalakli fon, CV/PDF, LEGO va reyting ekranlari zaxira bilan SHA-256 bo‘yicha o‘zgarmagan.
- Release himoyasi tekshirildi: haqiqiy imzo va ID yo‘qligida kutilgan rad javobi qaytdi. Bu muvaffaqiyatli production release build deb ko‘rsatilmaydi.

## Zaxira va fayllar

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/audit_fixes_20261023_193934`. 1121 ta fayl arxiv ichidan hash bilan tekshirilgan; `.git` ham kiritilgan. Build keshlar kiritilmagan. Androidning yangilashdan oldingi xususiy snapshoti ham shu zaxirada.

Asosiy o‘zgarishlar: `lib/features/fake_news/`, `lib/repositories/local_repository.dart`, `lib/data/catalog.dart`, `lib/core/memory.dart`, `lib/features/language_reference.dart`, `lib/pages/tools.dart`, `lib/data/lesson_content.dart`, `lib/pages/courses.dart`, `lib/pages/media_profile.dart`, `lib/main.dart`, Android release konfiguratsiyasi, testlar, runtime ma’lumotlar, CI va tekshiruv skripti.

## Tashqi talablar va haqiqiy cheklovlar

- Production release uchun foydalanuvchining doimiy ilova IDsi va haqiqiy imzo kaliti kerak. Maxfiy kalit/parol repoga qo‘shilmaydi. Bu ma’lumotlar so‘ralgan, hali berilmagan.
- iOS qurilmasida ishga tushirish tekshirilmadi: Mac’da to‘liq Xcode o‘rniga Command Line Tools tanlangan. Tizimga katta o‘zgarish kiritilmadi.
- Android jismoniy telefonda tekshirilmadi. Debug APK tayyor; release tezligi va hajmi o‘lchanmadi.
- Keng imlo qamrovi uchun huquqi va sifati tasdiqlangan katta lug‘at kerak. 398 shaklni «to‘liq til bazasi» deb ko‘rsatish noto‘g‘ri bo‘lardi.
- CI konfiguratsiyasi tayyor, lekin haqiqiy remote run bajarilmadi.
- Testlarning o‘tishi barcha mumkin bo‘lgan kelajak holatlarida xato bo‘lmasligini kafolatlamaydi. Ushbu ishda auditda qayta hosil qilingan xatolar regressiya testlari bilan yopildi.
