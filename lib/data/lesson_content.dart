class LessonContent {
  final String topic, title, concept, example, exercise;
  const LessonContent(
    this.topic,
    this.title,
    this.concept,
    this.example,
    this.exercise,
  );
}

String moduleLessonId(String module, String lesson) =>
    'lesson-v2:$module:$lesson';
const moduleContent = <String, LessonContent>{
  "Jurnalistik darslar": LessonContent(
    "source",
    "Manba va tekshiriladigan da’vo",
    "Yangilikda kim, nima, qayerda va qachon degan savollarni ajrating. Da’voni uning birlamchi manbasi bilan solishtiring. Taxminni tasdiqlangan fakt deb bermang.",
    "Xayoliy tahririyatga «Qaldirg‘och bog‘i yopildi» xabari keldi. Bog‘ning e’lonida faqat dushanba kuni ta’mir uchun yopilishi yozilgan. Sana va vaqtni tashlab ketish xabar ma’nosini o‘zgartiradi.",
    "Shu misol uchun manbasi va muddati ko‘rsatilgan ikki jumlali xabar yozing. Qaysi ma’lumotni yana tekshirish kerakligini alohida belgilang.",
  ),
  "Notiqlik": LessonContent(
    "speaking",
    "Bitta fikr, aniq tuzilma",
    "Nutqni asosiy fikr, dalil va xulosa shaklida tuzing. Tinglovchiga begona atamani tushuntiring. Shoshilish o‘rniga muhim fikrdan keyin qisqa pauza qiling.",
    "«Kutubxonaga ko‘proq kitob kerak» fikrini taklif, kuzatilgan ehtiyoj va aniq so‘rovga ajrating. Shaxsiy kuzatuvni barcha aholining fikri sifatida bermang.",
    "Bir daqiqalik chiqish rejasini yozing: kirish uchun bir jumla, asos uchun ikki dalil, yakunda bitta aniq taklif.",
  ),
  "Reportyorlik": LessonContent(
    "reporting",
    "Voqea joyida kuzatish",
    "Kuzatgan narsangiz, guvoh aytgan gap va rasmiy izohni alohida qayd eting. Vaqt hamda joyni yozing. Qarama-qarshi xabarlarni tekshirmasdan birlashtirmang.",
    "Xayoliy avtobus bekatida navbat ko‘rdingiz. Bu barcha yo‘nalishlar to‘xtaganini tasdiqlamaydi. Yo‘lovchi fikri, jadval va tashuvchi izohini solishtirish kerak.",
    "Uch ustunli qayd tuzing: o‘zim ko‘rdim, suhbatdosh aytdi, hali tasdiqlanmadi. Har bir ustunga ushbu misoldan bittadan yozuv kiriting.",
  ),
  "Maqola yozish": LessonContent(
    "lead",
    "Sarlavha va lid",
    "Sarlavha maqoladagi dalilga mos bo‘lsin. Lid asosiy yangilikni qisqa yetkazsin; keyingi paragraflar tafsilot va kontekst bersin. Bezakli gap bilan tekshirilmagan da’voni kuchaytirmang.",
    "«Butun shahar kitob o‘qiyapti» o‘rniga xayoliy kutubxonadagi bir tadbir haqida aniq sarlavha yozish mumkin. Tadbir ishtirokchilari haqidagi kuzatuv shahar bo‘yicha umumiy xulosa emas.",
    "Shu voqea uchun sarlavha, ikki jumlali lid va qo‘shimcha manba kerak bo‘ladigan bitta savol yozing.",
  ),
  "Intervyu": LessonContent(
    "source",
    "Ochiq savol va aniqlashtirish",
    "Suhbatdoshga javobni singdiradigan savoldan saqlaning. Ochiq savoldan keyin misol, sana va dalilni aniqlashtiring. Iqtibosni kontekstdan uzmang.",
    "«Loyiha juda yaxshi bo‘ldi, to‘g‘rimi?» savoli javobga yo‘naltiradi. «Loyihada nima o‘zgardi, buni qaysi natija ko‘rsatadi?» savoli tekshirish imkonini beradi.",
    "Bitta mavzu uchun uchta ochiq savol va har biriga bittadan aniqlashtiruvchi savol yozing. Faktni bahodan ajrating.",
  ),
  "Esse": LessonContent(
    "facts",
    "Tezis va asos",
    "Esseda markaziy fikrni aniq yozing. Har bir asosni misol bilan bog‘lang. Qarshi fikrni adolatli ifodalab, xulosaga qanday kelganingizni tushuntiring.",
    "«Yoshlar ko‘proq o‘qishi kerak» umumiy fikr. Uni shaxsiy kuzatuv, sabab va muqobil qarash bilan rivojlantirish mumkin. Bir tajribani hamma uchun dalil deb olmang.",
    "Kirish, ikki asos, qarshi fikr va xulosadan iborat esse rejasini yozing. Ishlatilgan fakt uchun manba talab qilinadigan joyni belgilang.",
  ),
  "Suhbat": LessonContent(
    "speaking",
    "Kasbiy motivatsiyani tushuntirish",
    "Tayyorgarlik suhbatida nima uchun jurnalistikani tanlaganingizni aniq misol bilan ayting. Bilmagan savolga taxminni fakt qilib javob bermang; tekshirish yo‘lingizni tushuntiring.",
    "«Men doim hammasini bilaman» o‘rniga o‘zingiz bajargan kichik ishni va undan o‘rgangan narsani ayting. Bo‘rttirilmagan misol keyingi savollar uchun asos beradi.",
    "O‘zingizni tanishtirish uchun 45 soniyalik reja yozing: qiziqish, bir tajriba, o‘rganmoqchi bo‘lgan ko‘nikma.",
  ),
  "Ishonchli gapirish": LessonContent(
    "speaking",
    "Kamera oldida ravon nutq",
    "Matnni mazmunli bo‘laklarga ajrating. Nafas olish va pauzalarni rejalang. So‘z yodlashdan ko‘ra fikr tuzilmasini eslab qoling; sinov yozuvini qayta tinglang.",
    "Xayoliy tadbir haqidagi uch jumlani bir nafasda aytish o‘rniga yangilik, kontekst va yakunga bo‘ling. Tezlik va ovoz balandligini alohida tekshiring.",
    "30 soniyalik sinov yozuvi rejasini tuzing. Tinglaganda ortiqcha takror, tushunarsiz atama va shoshilgan joylarni belgilang.",
  ),
  "Kamera bilan ishlash": LessonContent(
    "camera",
    "Kadr, yorug‘lik va ovoz",
    "Suratga olishdan oldin kadr chegarasi, yuzga tushayotgan yorug‘lik va ovozning eshitilishini tekshiring. Qisqa sinov yozuvi qiling. Montajda voqea ma’nosini o‘zgartirmang.",
    "Xayoliy suhbatda orqadagi kuchli deraza yuzni qorong‘i ko‘rsatishi mumkin. Kadrni o‘zgartirishdan oldin ovozni ham tekshiring: chiroyli tasvir eshitilmaydigan suhbatni tuzatmaydi.",
    "Tasvirga olish uchun nazorat ro‘yxati tuzing: kadr, fon, yorug‘lik, ovoz, sinov yozuvi, zaxira. Har biri qanday tekshirilishini bir jumlada yozing.",
  ),
};
