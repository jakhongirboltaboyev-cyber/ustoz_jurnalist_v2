# Sinov va o‘lchov natijalari — 2026-10-16

`flutter analyze`: **No issues found**. `flutter test`: **69/69 o‘tdi** (37 boshlang‘ich, 32 yangi yadro testi). To‘liq loglar: flutter-analyze.txt, flutter-test.txt. Android yig‘ilish o‘tdi. Bu release sertifikati emas.

## Majburiy vaziyatlar

| № | Vaziyat | Dalil |
|---|---|---|
| 1 | Yangi foydalanuvchi | engine_test: cold start → haqiqiy bepul daily-v1 |
| 2 | Xato mavzu | wrong topic → aynan lesson-source, xato event IDsi sababda |
| 3 | Yaxshi natija | perfect → hali tugatilmagan source-v1 demo |
| 4 | Fake News qiziqishi | game outcomes → source darsi; tugagan yagona case qayta “yangi” emas |
| 5 | Bepul darsdan keyin | completed lesson chiqariladi; repeated sessions/days bo‘lsa paid eligibility |
| 6 | Kursni rad qilish | 14 kunlik paid cooldown |
| 7 | Takrorlanish | harmless rebuild barqaror; barcha skip→majburlamaydigan bo‘sh holat |
| 8 | Bir hafta kirmagan | pending dars davom ettirish, ball/jazo yo‘q |
| 9 | Offline | sof Dart qoidalar va real Android airplane=1, wifi=0, data=0; active network none, ping unreachable |
| 10 | Qayta ochish | repository roundtrip, FileRepository testi va Android qayta yig‘ish/ochishdan keyin feedback/dars saqlangan |
| 11 | Tozalash | core history to‘liq o‘chadi, .previous ham tozalanadi; CV/LEGO/dars/reyting qoladi |
| 12 | Duplicate | event ID va feedback ID qayta kelganda hisoblanmaydi |
| 13 | Yo‘q content | registry haqiqiy IDlarga mos; unavailable/missing ID adapterdan o‘tmaydi |
| 14 | Bo‘sh katalog | exception emas, null recommendation |
| 15 | Sana/TZ | local calendar day saqlanadi, DST arifmetikasi, yangi kun daily eligibility, 90 kunlik prune |
| 16 | Migratsiya | eski root v1/core yo‘q → additive coreVersion1; bir marta haqiqiy outcomes; visits to‘qilmaydi; future format readOnly |
| 17 | Regressiya | mavjud CV/PDF/LEGO/5 bo‘lim/svayp/til testlari; yadro 320/390/768, 1.5 text scale |
| 18 | Sabab dalili | failed outcome ID, pending ID, prerequisite + repeated actions; bir completion faqat eng so‘nggi accepted decisionga |

32 yangi test: models2 + memory7 + migration2 + engine13 + adapters5 + home3. Internet uzilganligi haqiqiy emulator darajasida tekshirildi; bir nechta jismoniy telefonda sinov bajarilmadi. iOS uchun to‘liq Xcode/CocoaPods yo‘q; iOS sinovi bajarilmagan.

## Android offline dalillari

API36 emulator-5554, x86_64 debug. Tizim vaqt zonasi Asia/Tashkent. Samolyot rejimida bosh sahifa → oldingi xatolardan “Jurnalistik mas’uliyat” → bepul dars → yakunlash → keyingi tavsiya. Accepted/completed/dismissed feedback diskda bor, qayta ochilganda saqlangan. CV oldingi qiymatlari aynan bir xil. android-storage-verification.json dagi barcha checks true. Screenshots/01–08 — haqiqiy qurilma tasvirlari; nomlari haqiqiy mazmunini bildiradi, mockup emas.

Boshlang‘ich snapshot migrationdan oldin 1901 bayt kuzatildi; yadroli boshlang‘ich 4136 bayt, amallardan keyin 6652, qayta ochilganda 7784 bayt. Oxirgi core JSONning o‘zi 5538 bayt, 15 noyob hodisa. Demo test amallari lokal tarixda qoldi; foydalanuvchining shaxsiy tarixini qurilmada tozalash sinovi qilinmadi (tozalash avtomatik vaqtinchalik repositorylarda tekshirildi).

Tarmoqning oldingi holati (airplane0/wifi1/data1) sinovdan keyin tiklandi. Android tarmoq o‘chirish holati MacBook tizim sozlamalarini o‘zgartirmaydi.

## Ishlash tezligi va xotira

`tool/core_benchmark.dart`: shu Intel Mac’dagi Dart CLI JIT, har hajm uchun 5 warmup + 50 rank. JSON hajmi haqiqiy UTF-8 kodlash bilan.

| Hodisa | JSON bayt | Rank mediana | Rank p95 | Rank max | Yaratish+encode/decode |
|---|---:|---:|---:|---:|---:|
| 0 | 177 | 0.308 ms | 0.573 ms | 0.905 ms | 15.390 ms |
| 500 | 97081 | 2.648 ms | 4.327 ms | 5.333 ms | 42.442 ms |
| 2000 | 390456 | 10.380 ms | 11.981 ms | 12.380 ms | 50.692 ms |

CLI 2000 event oxiridagi RSS: 206835712 bayt (~197.3 MiB), Dart runtime/JIT/GC ham shu son ichida. Bu faqat core uchun allocated heap yoki 4GB telefon natijasi emas. Case’lar bitta jarayonda, xotira delta qiymati aniq core allocations o‘lchovi emas.

Android umumiy debug ilova PSS: start 305512 KiB (~298.4 MiB), navigatsiyadan keyin 323531 KiB (~316.0 MiB), qayta ochilganda 302656 KiB (~295.6 MiB). RSS raw loglarda. Emulyator OS MemTotal=2531832 KiB (~2.41 GiB); bu 4GB jismoniy telefon o‘rnini bosmaydi. Hamma mavjud ilova modullari xotiraga kiradi, faqat core emas.

`am start -W`: COLD TotalTime=7012 ms, WaitTime=7014 ms. Bu umumiy debug Activity ochilishi; core rank vaqti emas, 60fps yoki tez startup isboti emas. Birinchi kadrlarda emulator frame-skip loglari bor. **Tez sovuq ochilish talabi hali to‘liq tasdiqlanmagan.** Release/profile va jismoniy 4GB qurilmada startup/heap/frame benchmark kerak. Mavjud Intel/Impeller cheklovlari yashirilmaydi.

## Xavfsizlik va cheklovlar

Protected-work-verification.json: oldindan mavjud til/imlo ishlarining 80 fayli SHA-256 bo‘yicha o‘zgarmagan. Tahlilchi/O‘girish tuzatilmagan va to‘liq ishlaydi deb e’lon qilinmaydi. Core tarmoq APIga ega emas. Soxta xarid, yangi reyting ballari, server yoki ML modeli yo‘q. To‘lov/statistik conversion effekti o‘lchanmagan. Har qanday KPI o‘sishi uchun haqiqiy ko‘p kunlik kuzatuv va foydalanuvchi roziligi asosidagi alohida baholash zarur.
