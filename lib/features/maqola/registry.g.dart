// Generated from the supplied Maqola ZIP. Do not edit.
part of 'model.dart';

const maqolaLessons = <MaqolaLesson>[
  MaqolaLesson(order: 1, slug: "01_maqola_nima", title: "Maqola nima? — Maqola yozish texnikasi", asset: "assets/maqola/darslar/01_maqola_nima.md", video: "https://youtu.be/evM0RnNDhVY"),
  MaqolaLesson(order: 2, slug: "02_sarlavha", title: "Sarlavha qo‘yishning uch usuli", asset: "assets/maqola/darslar/02_sarlavha.md", video: null),
  MaqolaLesson(order: 3, slug: "03_lid_oyin", title: "Lid — «Muharrir bo‘l!» interaktiv darsi", asset: "assets/maqola/darslar/03_lid_oyin.md", video: null),
  MaqolaLesson(order: 4, slug: "04_umumiy_malumotlar_manbalar", title: "Umumiy ma’lumotlar va manbalar bilan ishlash", asset: "assets/maqola/darslar/04_umumiy_malumotlar_manbalar.md", video: null),
  MaqolaLesson(order: 5, slug: "05_xulosa", title: "Xulosa yozish texnikasi", asset: "assets/maqola/darslar/05_xulosa.md", video: null),
  MaqolaLesson(order: 6, slug: "06_xabar", title: "Xabar yozish qoidalari", asset: "assets/maqola/darslar/06_xabar.md", video: null),
  MaqolaLesson(order: 7, slug: "07_tanqidiy_maqola", title: "Tanqidiy maqolalar", asset: "assets/maqola/darslar/07_tanqidiy_maqola.md", video: null),
  MaqolaLesson(order: 8, slug: "08_ijodiy_maqola", title: "Ijodiy maqola", asset: "assets/maqola/darslar/08_ijodiy_maqola.md", video: null),
];

const leadStages = <LeadStage>[
  LeadStage(title: "eng qiziq nuqta", situation: "maktab kutubxonasi ochilishi kuni o‘quvchilar eshik oldida to‘plandi, ammo kutilmagan muammo yuz berdi.", options: ["«Kutubxona ochilishi bekor qilindi.»", "«Yangi kutubxona eshigi oldida yig‘ilgan o‘quvchilar kutilmagan vaziyatga duch keldi.»", "«Bugun bir maktabda kutubxona ochilishi rejalashtirilgan edi.»"], expected: 1, explanation: "B voqeani qiziqarli tomondan ochadi, natijani o‘zboshimchalik bilan to‘qimaydi."),
  LeadStage(title: "shaxsiy pozitsiya", situation: "yangi bog‘ ochilgan, ammo piyodalar kirishi noqulay. Muallif fikr maqolasi yozyapti.", options: ["«Bog‘ning qiymati faqat daraxtlari bilan emas, unga odamlar qanchalik bemalol kira olishi bilan ham o‘lchanadi.»", "«Shaharda yangi bog‘ ochildi.»", "«Bugun soat 10:00 da bog‘ning ochilish marosimi bo‘ldi.»"], expected: 0, explanation: "A pozitsiyani ochib beradi; uni oddiy xolis xabar bilan adashtirmang."),
  LeadStage(title: "keskin tanqid", situation: "piyodalar yo‘lagidagi qoplama uzoq vaqtdan beri ta’mirlanmagan; tasdiqlangan surat va murojaatlar bor.", options: ["«Barcha mas’ullar o‘z ishini bilmaydi.»", "«Piyodalar yo‘lagidagi buzilgan qoplama suratlarda ko‘rinadi. Ta’mir nega haligacha amalga oshirilmagan?»", "«Yo‘lak yaxshi emas ekan.»"], expected: 1, explanation: "B dalilli va tekshirish mumkin bo‘lgan tanqid; A asossiz umumlashtirish."),
];
