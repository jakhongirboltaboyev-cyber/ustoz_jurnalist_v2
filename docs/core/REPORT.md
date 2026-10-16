# Yagona lokal aqlli yadro — yakuniy hisobot

2026-10-16. Loyiha: /Users/macbookpro/Documents/ustoz_jurnalist_v2. Branch: feature/local-adaptive-core-20261016.

## 1. Nima yaratildi?

Memory, Analysis, Decision, Recommendation va Feedback qatlamli lokal moslashuvchan yadro yaratildi. Bosh sahifada mavjud rivojlanish kartasi joyida bitta **BUGUNGI QADAM** bor. Sabab, o‘tkazish, tarix, lokal metrikalar, shaxsiylashtirishni o‘chirish/tozalash mavjud. Logo, kapalaklar, shior, svayp va pastki menyu saqlandi.

## 2. Qaysi bo‘limlarga ulandi?

Kunlik test, mini/legacy demo darslar, kurslar, mavjud bitta Fake News vaziyati, CV tugallanganligi, media/saqlanganlar va LEGO tahriri. Tahlilchi/O‘girish uchun faqat xizmat ochilishi chegarasi mavjud; ularning kodlari tuzatilmadi, matnlari olinmaydi. Ushbu xizmatlar to‘liq ishlaydi deb e’lon qilinmaydi. Mavjud CV/PDF/reyting regressiya testlari o‘tdi.

## 3. Qaror qanday chiqadi?

Mavjud kontentdan qiziqish, mavzu xatolari, tugallanmagan ish, davomiylik, yangilik, oldingi yakunlash va rad etish omillari bo‘yicha deterministik baholanadi. Teng holatda ID tartibi. Sabab va dalil event IDlari saqlanadi. Sovuq boshlanishda bepul test; xatoda tegishli bepul dars. Oddiy rad etish 2 kun, paid 14 kun cheklanadi; hammasi rad etilsa majburlanmaydi. Texnik tavsiya bahosi CVning 100 ballik reytingi emas.

## 4. Qaysi ma’lumot ishlatiladi?

Tashrif sanasi, haqiqiy content/session/event IDlari, ochish/boshlash/yakunlash/saqlash, mavzu bo‘yicha to‘g‘ri-xato, recommendation feedback. Imlo matni, tarjima/o‘girish matni, CV matni, ism/email/telefon kuzatuvga kirmaydi. 90 kunlik mahalliy shaxsiylashtirish; eski learning/CV bazasi saqlanadi. Core tarixini tozalash oldingi snapshot nusxasini ham tozalaydi; o‘chirish OS/tashqi zaxiralarni avtomatik yo‘q qilmaydi. Buzilgan snapshot readOnly, asl fayl saqlanadi; tiklash tartibi ARCHITECTURE.md da. Eski v1 bazaga qo‘shimcha coreVersion1 migratsiyasi testdan o‘tgan.

## 5. Internet butunlay o‘chirilganda nima ishladi?

Android API36 emulyatorida airplane=1, wifi=0, data=0, active network none, ping unreachable holati tasdiqlandi. Ilova offline qayta ochildi; xato mavzudan bepul darsga tavsiya, dars yakunlash, keyingi taklif, rad etish, test/demo o‘yin sahifalari va lokal tarix ishladi. Qayta ochishda feedback/dars saqlandi, CV aynan bir xil qoldi. 8 haqiqiy skrinshot va shaxsiy ma’lumotsiz storage tekshiruvi saqlangan. Tarmoq sinovdan keyin oldingi 0/1/1 holatiga qaytarildi.

## 6. Qaysi testlar o‘tdi?

**flutter analyze: No issues found. flutter test: 69/69.** Shundan 32 ta yangi core testi. Majburiy 18 vaziyatning dalil jadvali TEST_RESULTS.md da. 320/390/768 o‘lcham va core uchun 1.5 text scale sinovi bor. Android debug build/run ishladi. iOS sinovi bajarilmadi: xcodebuild to‘liq Xcode talab qiladi, CocoaPods topilmadi.

O‘lchov: 2000 hodisa uchun Mac Dart JIT rank medianasi **10.380 ms**, p95 **11.981 ms**, JSON **390456 bayt**. Android umumiy ilova debug PSS start **298.4 MiB**, amallardan keyin **316.0 MiB**; core uchun alohida heap o‘lchovi emas. Emulyator sovuq Activity ochilishi **7.012 soniya**. Shuning uchun tez startup/4GB jismoniy qurilma talabi hali to‘liq tasdiqlanmagan. 60fps, batareya yoki real retention/conversion o‘sishi o‘lchanmagan. Raw o‘lchovlar va aniq cheklovlar TEST_RESULTS.md da.

## 7. Nimalar hali tayyor emas?

Haqiqiy to‘lov/xarid, backend, auditoriya KPI statistikasi, yangi kunlik savol to‘plamlari va yangi Fake News vaziyatlari yo‘q. Pullik tavsiya uchun mos bepul prerequisite va kamida 3 alohida sessiya/2 kundagi dalil shart. Hozir faqat esse asoslari bilan bog‘langan abituriyent kursi shartli mos; kamera/notiqlik kursida tekshirilgan bepul prerequisite yetishmaydi, shuning uchun avtomatik paid taklifga kirmaydi. Mos kelmaydigan kursni majburlamaydi. Xarid o‘rniga course-open deyiladi, lokal qiziqish alohida. Bazani avtomatik ustidan yozib tiklash yo‘q; manual xavfsiz nusxa yo‘li bor.

## 8. Haqiqiy AI ishlatildimi?

Yo‘q. Bu **izohlanadigan algoritmik moslashuvchan tavsiya tizimi**. LLM, generativ model, pullik API, server yoki onlayn baza qo‘shilmadi. Kelajak model uchun LocalRecommendationStrategy interfeysi bor; model faqat baseline’dan o‘lchanadigan foyda bersa, alohida kelishuv bilan.

## 9. Git va zaxira

Boshlang‘ich: 1985f93. Bosqichlar: 58c2f9a audit; 682fd08 shartnomalar; 8129e87 xotira/migratsiya; e121ea7 tavsiya; 7a99f89 adapterlar; 41b9387 bosh sahifa; 3344621 offline sinov/o‘lchov. Ushbu hisobotning yakuniy commit hashi chatda beriladi.

Zaxira: /Users/macbookpro/Documents/ustoz_jurnalist_backups/core_start_20261016_224457 — source-state.tar.gz (267 manba fayli), working-tree.patch, history.bundle. Oldingi to‘liq zaxira va Git tarixi saqlangan. Hech narsa bulutga yuklanmadi. Oldindan mavjud til/imlo ishlarining 80 fayli SHA-256 bo‘yicha o‘zgarmagan; ular ushbu commitlarga kiritilmagan. Shu sabab umumiy working tree foydalanuvchining avvalgi o‘zgarishlari bilan dirty qoladi. Sinov qayta yaratgan 10 PDF fixture boshlang‘ich commitdagi holatiga qaytarildi; PDF dizaynlari o‘zgartirilmadi.

## 10. Keyingi bosqichga aynan nima yetishmaydi?

- Release/profile rejimida va 4GB jismoniy Android’da sovuq start, heap, frame va batareya tekshiruvi; debug 7 soniyalik startning sababini ajratish.
- To‘liq Xcode/CocoaPods va iOS qurilma sinovi (tizim sozlamalari bu vazifada o‘zgartirilmadi).
- Muharrir tasdiqlagan yangi savollar/vaziyatlar va aniq mavzuga mos bepul→to‘liq kurs kontenti.
- Ko‘p kunlik haqiqiy foydalanishda tavsiyalar foydasini tekshirish; lokal metrikani auditoriya retention yoki sotuv o‘sishi deb e’lon qilmaslik.

Keyingi katta bosqich boshlanmadi.
