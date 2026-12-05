# Native PR integratsiyasi — yakuniy tekshiruv, 2026-12-06

## Natija va chegaralar
Media/PDF xatolari bartaraf: barcha 632 PR testi o‘tdi. Flutter 417 passed, backend 210 passed / 4 skipped. Native monitoring va besh modulning 7 ta render skrinshoti screenshots/ ichida. Bular haqiqiy Flutter widget renderlari, sun’iy HTTP fixture bilan; Android yoki iOS qurilmasidan olingan deb ko‘rsatilmaydi.

Android to‘liq ish kuni E2E yakunlanishi hali tasdiqlanmagan; test APK yig‘ilib o‘rnatildi. Uzoq kutgan dastlabki test runner to‘xtatildi; testdagi real async kirish va doimiy home animatsiyasi kutishi chegaralanib qayta sinov boshlandi. Oxirgi natijani evidence/android* logidan tekshiring. Haqiqiy telefon ulanmagan. Xcode o‘rnatilmagan, iOS build/Simulator tekshiruvi bajarilmadi.

## Uch xatoning asl sababi va tuzatish
press_room/documents.py va publishing/media.py Swift yordamchilarini sovuq keshda 120 soniyada kompilyatsiya qilishga urinadi; timeout umumiy unavailable xabariga aylantirilgan. Alohida cold-cache media kompilyatsiyasi exit=0 bilan 141.91 soniya oldi. SDK va frameworklar mavjud; fayl algoritmi xato emas.
Avvalgi yadro baytlari va source-preservation testlari saqlandi. Yangi pr_center/native_preflight.py ikki mavjud yordamchini o‘zlarining aynan eski SHA cache manziliga 600s chegarada tayyorlaydi; backend/pr_center_local.py requests qabulidan oldin uni chaqiradi. Native ijro va fayl xavfsizlik chegaralari o‘zgarmadi. 632 regression yakuniy logi evidence/pr.txt.

## Dizayn taqqoslash
Manba: PR repo evaluation/monitoring/reference/08_monitoring_maket.html va evaluation/platform_sync/browser/screenshots/approved-reference-390.png. Tartib Telegram → Instagram → Facebook, uch karta bir qatorda, nom/logo va yangi izoh alohida bosiladi. Post statistikasi faqat post ko‘rinishida. To‘rt tasnif saqlangan. Native Flutter ilovaning mavjud appTheme() dizayn tizimidan foydalanadi: original HTML bilan pikselma-piksel bir xil emas (tashqi padding, shrift va native app bar farq qiladi). Dizayn qayta o‘zgartirilmadi. Ikki zona va 320px/katta matn/dark regressiya testlari o‘tgan.

## Regression qamrovi
Butun Flutter suite Tahlilchi, O‘girish, Suflyor, kurslar, CV, Chat va account testlarini o‘z ichiga oladi; real Google/Apple login sinovi emas. Analyze 5 ta oldindan mavjud warning bilan tugagan, yangi warning yo‘q. Testlar qayta yaratgan CV PDF dalillari zaxiradagi asl baytlariga qaytarilgan. Avvalgi dirty o‘zgarishlar commitga qo‘shilmagan.

## APK
Desktop: /Users/macbookpro/Desktop/Ustoz_Jurnalist_PR_20261206_release.apk
Mavjud release signing bilan yig‘ilgan, apksigner v2 verified, 1 signer. 97,302,773 bayt. SHA256: 27f1d0af40ab3d83de870cf3cb0c8bc993a05388095a5c2298eda532ba61b445.
Package: uz.ustozjurnalist.app. Model GGUF/safetensors/ONNX vaznlari yo‘q. Debug/demo dart-define yoqilmagan; synthetic login releasega kiritilmagan. Bu APK production serverida native PR route mavjudligini anglatmaydi: production ataylab o‘zgartirilmadi. Telefonda PR API bilan to‘liq tekshiruv uchun oldindan mavjud account auth bilan ishlaydigan, HTTPS orqali ochilgan alohida ruxsatli sinov serveri kerak; hozirgi local synthetic server faqat debug sinovi uchun.

## O‘lchovlar
Joriy universal release APK: 97.30MB. Android integration DEBUG jarayoni PSS=369551KiB, RSS=460928KiB; bu release RAM ko‘rsatkichi emas. Lokal sun’iy monitor.summary 20 ketma-ket authenticated so‘rov: median36.33ms, max56.09ms. Emulator 350% dan ko‘p CPU ishlatgan, bu PR server yuklamasi sifatida talqin qilinmaydi. Eski versiyaning bir xil muhitdagi APK/RAM/startup/server-CPU baseline o‘lchovi olinmagan: o‘sish foizi va ochilish tezligi farqi noma’lum, nol deb belgilash mumkin emas. Bu talab to‘liq bajarilmagan.

## Saqlash va xavfsizlik
Branch feat/ustoz-pr-native-20261205. Oldingi app0db2964 va PRfbc75eb commitlari saqlangan; yangi yakuniy commitlar git log orqali olinadi. Mavjud ikki private backup katalogi saqlangan. Push/deploy, production Neon/Render/Telegram, haqiqiy akkaunt/platforma nashri/o‘chirish va model o‘qitish bajarilmagan. Demo fixture skrinshotlari docs ichida, Flutter assetsga qo‘shilmagan.

## Qabulga qolgan ishlar
Android E2E'ni muvaffaqiyatli yakunlash, haqiqiy telefon va Xcode bo‘lganda iOS sinovi; oldingi/yangi release bilan bir xil sharoitda hajm/RAM/ochilish/server CPU A/B o‘lchovi. Shu bandlar tasdiqlanmaguncha integratsiyani to‘liq qabuldan o‘tgan deb bo‘lmaydi.

Yakuniy Android retry: FAIL — ADB am force-stop timeout va package service Broken pipe (32), app ishga tushmadi. Qurilma ma’lumotlari tozalanmagan.
