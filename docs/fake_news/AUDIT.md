# Fake News integratsiyasi auditi

Boshlang‘ich HEAD a5d633e, branch feature/local-adaptive-core-20261016. Yangi branch feature/fake-news-native-integration. Diskda 73GiB bo‘sh. Oldindan mavjud til/imlo o‘zgarishlari ushbu vazifaga qo‘shilmaydi va o‘zgartirilmaydi. Tashqi lokal source-state.tar.gz, working-tree.patch va Git history.bundle zaxirasi yaratildi; oldingi zaxiralar saqlanadi. ZIP SHA-256 zaxirada.

ZIP 7 fayl: index.html, game.js, styles.css, brand-mark.png, README.md va 2 namuna skrinshoti. Haqiqiy mexanika game.js da: 3 rol, 9 xayoliy vaziyat, har birida 3 dalil. Muhbir 1, Tahlilchi 2 manba tekshiradi. Troll haqiqiy 3 vaziyatni olmaydi, 6 deceptive vaziyatda 3 usuldan birini tanlaydi va kuchli fosh qiluvchi manbani topadi. 74/48% reaksiya shartli, odamlar statistikasi emas. NPC matnlari tayyor satrlar, generativ AI emas.

Prototip ball formulasi saqlanadi; faqat o‘yin ochkosi. Muhbir/Tahlilchi tasnif va dalil sifati, dastlabki shubha; Troll usul mosligi va kuchli tekshiruv. Canonical check maydoni yagona qabul qilinadigan dalil emas: original finish har qanday strength=2 dalilni Troll uchun to‘g‘ri hisoblaydi. 540 original JS hisob kombinatsiyasi alohida test fixturega olindi. HTML script ishga tushirilmadi; izolyatsiyalangan VMda faqat ko‘rilgan ma’lumot literal va finish funksiyasi sinov uchun ishlatildi.

Mavjud yo‘l: home.dart → FakeNewsPage (learning.dart); core_step.dart ham shu sahifaga kiradi. Eski sahifa bitta source-v1 demo savoli, yangi o‘yin emas. Almashtirishdan avval yangi Dart dvigatel alohida unit test qilinadi. WebView va yangi paket ishlatilmaydi. Brend uchun ZIPdagi boshqa logo emas, ilovaning original PNG resurslari ishlatiladi.

Yadroga har bir scenario uchun alohida content ID va source outcome yuboriladi. Rol, qarorlar, tekshirilgan manbalar, xatolar, vaqt lokal game resultda saqlanadi. Eski source-v1 tarix buzilmaydi, yangi 9 vaziyat bilan aralashtirilmaydi. CV ratingEvent/ball berish kerak emas.
