# Fake News — native Flutter integratsiya hisoboti

2026-10-17. Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`. Branch: `feature/fake-news-native-integration`.

## 1. Ilova ichida ishlaydigan o‘yin

Mavjud bosh sahifadagi Fake News svayp kartasi yangi native Flutter o‘yinini ochadi. Yo‘l: bosh sahifa → rol/vaziyat → 3 bosqichli raund → natija → qayta o‘ynash yoki bosh sahifa. WebView, server, internet yoki AI API ishlatilmagan; yangi paket qo‘shilmagan.

ZIPdagi **9 ssenariy va 27 dalil** aynan saqlandi. Native data original JS ma’lumotiga tengligi source-verification.json bilan tekshirildi. Barcha shahar, odam, kanal va hodisalar xayoliy deb ko‘rsatiladi.

- **Muhbir:** dastlabki taassurot, faqat 1 manbani tekshirish, nashr/rad/kontekst qarori.
- **Tahlilchi:** dastlabki taassurot, 2 manbagacha solishtirish, haqiqiy/soxta/chalg‘ituvchi tasnifi.
- **Troll:** 3 usuldan birini tanlash, original 74/48% shartli reaksiya, soxta xabarni fosh qiladigan kuchli manbani topish. Haqiqiy odamlarga xabar yuborilmaydi.

Original prototipga muvofiq Troll faqat 6 ta soxta/chalg‘ituvchi vaziyatni oladi. Tasdiqlangan 3 vaziyat Muhbir va Tahlilchida ochiladi. Shu sabab 27 emas, **24 ruxsat etilgan rol–vaziyat kombinatsiyasi** bor; ularning barchasi unit sinovida yakunlandi. Barcha 9 post Flutter ekranida ochilishi ham tekshirildi.

Dalil limiti va bosqich tartibi dvigatelda tekshiriladi. Dublikat tekshiruv/savolga erta yakunlash qabul qilinmaydi. Natijani ikki marta saqlash bitta yozuv bo‘lib qoladi. Replay oxirgi 4 vaziyatni imkon qadar takrorlamaydi; qo‘lda vaziyat tanlash ham bor.

## 2. Lokal natija va yadro

`fakeNewsRounds` mavjud snapshotga ixtiyoriy maydon sifatida qo‘shildi. Eski dars/CV/LEGO/reyting va source-v1 demo tarixi saqlanadi. Rol, ssenariy IDsi, dastlabki taassurot/usul, ochilgan dalillar, yakuniy qaror, o‘yin ochkosi, faktcheking xatolari va vaqt telefonda saqlanadi. Tiklashda ochko qarorlardan qayta tekshiriladi.

Yadroga har bir vaziyat uchun `fake-news:<id>` va typed FictionalGameDetails uzatiladi. Noto‘g‘ri dalil/xulosa source mavzusini mustahkamlashga sabab bo‘lishi mumkin. Natijadan mavjud `lesson-source` bepul darsiga ixtiyoriy o‘tish bor. Shaxsiylashtirish o‘chirilgan bo‘lsa yadro kuzatuvi yozilmaydi, o‘yin natijasi esa lokal saqlanadi.

**O‘yin 0–100 ochkosi CV reytingi emas. Yangi ratingEvent yoki tasdiqlanmagan CV balli berilmaydi.** Original JSdagi 540 hisob holati bilan Dart ochkosi aynan mos keldi. Shartli Troll auditoriya foizi ham real o‘lchov emas.

## 3. Haqiqiy Android sinovi va skrinshotlar

Android API36 emulator-5554 da APK o‘rnatildi (`install -r`, ilova ma’lumotlari tozalanmadi). Samolyot rejimi, Wi-Fi/mobil internet o‘chiq, active default network none, ping unreachable holatida:

1. Bosh sahifadagi svayp kartasidan o‘yinga kirildi.
2. Muhbir, Tahlilchi va Troll bilan water/Sadaf ssenariysida 3 to‘liq raund o‘ynaldi; har biri 100/100. Reporter 1, analyst 2 manba, Troll usul va fosh qiluvchi manba tanladi.
3. Natijadan replay boshqa vaziyatni ochdi.
4. Natijadan bosh sahifaga qaytildi.
5. Ilova force-stop bilan yopib, offline qayta ochildi. Uch rol natijasi, qarorlar va yadro tafsilotlari aynan saqlandi; takroriy ID yo‘q. CV va reyting qayta ochishda o‘zgarmadi.

Dalillar: `android-verification.json`, `android-offline.txt`, `android-reopen.txt`, `screenshots/`. Muhbir/Tahlilchi/Troll vaziyat, dalil va natija ekranlari hamda boshlanish/replay/home/reopen rasmlari haqiqiy emulyatordan olingan. Barcha 9 vaziyatni qurilmada birma-bir tugatish da’vo qilinmaydi: 9 vaziyat/24 kombinatsiya avtomatik, 3 rol to‘liq raundi haqiqiy Android’da tekshirilgan. Tarmoq sinovdan keyin oldingi airplane0/wifi1/data1 holatiga qaytarildi.

## 4. APK

`APK.json` faylida aniq manzil, hajm, SHA-256 va ABI tekshiruvi bor. **Debug sinov APK**, Android API24+ (Android7+) uchun, ARM64 va x64 Flutter engine’lari bilan. Emulyatorda aynan shu APK o‘rnatilib sinovdan o‘tdi. Bu Play Store uchun release/signing tayyorligi da’vosi emas. APK bulutga yoki Git’ga yuklanmadi; foydalanuvchi natija katalogida saqlandi.

## 5. O‘zgartirilgan fayllar

Yangi:
- `lib/features/fake_news/engine.dart`: rol, vaziyat, bosqich, ochko, validatsiya va replay tanlovi.
- `lib/features/fake_news/scenarios.dart`: ZIPdagi 9 original vaziyat.
- `lib/features/fake_news/screen.dart`: native ekranlar va lokal save/retry.
- `test/fake_news/engine_test.dart`, `storage_test.dart`, `widget_test.dart`.
- `test/fixtures/fake_news_js_parity.json`: 540 original hisob vektori.
- `docs/fake_news/`: audit, loglar, skrinshotlar va tekshiruvlar.

Minimal zarur ulanish:
- `lib/features/learning.dart`: mavjud FakeNewsPage nomi saqlanib, yangi ekranga delegatsiya qilindi; eski bitta demo UI almashtirildi.
- `lib/data/catalog.dart`: yangi natijalarni saqlash/tiklash va yadro adapteri.
- `lib/core/models.dart`: o‘yin uchun typed qo‘shimcha event tafsiloti, eski eventlar bilan mos.
- `lib/core/content_catalog.dart`: 9 haqiqiy o‘yin vaziyati; eski demo tavsiya sifatida o‘chirildi, tarixi qoladi.
- `lib/features/core_step.dart`: tavsiya tegishli ssenariyni oldindan tanlaydi.
- `test/core/engine_test.dart`, `test/ecosystem_navigation_test.dart`: yangi Fake News yo‘liga mos tekshiruvlar.

**Bosh sahifa kodi, asl logo, kapalaklar, kurslar, CV/PDF va oldingi til/imlo ishlari o‘zgartirilmadi.** protected-files.json dagi 83 fayl zaxira bilan SHA-256 bo‘yicha aynan bir xil. Sinov qayta yaratgan 10 PDF fixture boshlang‘ich holatga qaytarildi. Oldindan mavjud saqlanmagan ishlar commitlarga qo‘shilmadi.

## 6. Git va sinov natijalari

Boshlang‘ich HEAD: `a5d633e`. Yangi branch: `feature/fake-news-native-integration`.

- `bc1f994`: eski sahifani almashtirishdan avval alohida dvigatel va 540 parity vektori; 6 unit test o‘tdi.
- `6fb85a7`: native UI, lokal natijalar va yadro integratsiyasi. APK shu runtime kodidan yig‘ilgan.
- Yakuniy hujjat/dalil commit identifikatori chat yakunida beriladi.

`flutter analyze`: **No issues found.** `flutter test`: **84/84 o‘tdi**. Shundan 15 ta yangi Fake News testi; 540 hisob vektori ulardan bitta test ichida solishtiriladi. Eski CV/PDF/LEGO/kurs/navigatsiya va oldindan mavjud til testlari ham o‘tdi. 320/390/768 ekranlar, 1.5 matn masshtabi, uch rol, 9 post, 24 role/case kombinatsiya, noto‘g‘ri ochko, dublikat, eski snapshot va opt-out tekshirildi.

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/fake_news_start_20261016_235759` — source-state.tar.gz, working-tree.patch, history.bundle, ZIP SHA-256. Oldingi zaxiralar va Git tarixi saqlanadi. Working tree faqat oldindan mavjud til/imlo ishlari sabab dirty qoladi.

## 7. Hali bajarilmagan ishlar

- iOS build/qurilma sinovi: to‘liq Xcode mavjud emas; tizim sozlamalari o‘zgartirilmadi.
- Jismoniy Android telefon va release/performance tekshiruvi bajarilmadi; debug emulyator sinovi bilan cheklanadi.
- Tugallanmagan raund o‘rtasidagi tanlovlar app yopilganda tiklanmaydi; **yakunlangan natijalar** saqlanadi.
- Brauzer localStorage tarixi ZIPda yo‘q va avtomatik import qilinmagan.

Server, haqiqiy yangilik tarqatish, AI, to‘lov va yangi CV reyting formulasi qo‘shilmadi. Keyingi bosqich boshlanmaydi.
