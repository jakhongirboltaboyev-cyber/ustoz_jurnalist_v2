# Ustoz jurnalist 2.0

Android va iOS uchun Flutter interfeysi. Barcha kontent DEMO; backend, autentifikatsiya, to‘lov va haqiqiy AI integratsiyasi mavjud emas.

## Ishga tushirish

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d <device-id>
```

Android emulyatori yoki telefonni ulang. iOS uchun to‘liq Xcode va simulator kerak. Ushbu Mac’da tekshiruv paytida Android emulyatori va mobil qurilma mavjud emas edi.

## Tuzilma

- `lib/main.dart`: ilova va beshta asosiy navigatsiya bo‘limi; bosh sahifa.
- `lib/ui/design.dart`: dizayn tizimi va umumiy komponentlar.
- `lib/data/catalog.dart`: demo kurslar va sessiya holati.
- `lib/pages/courses.dart`: kurs, yo‘nalish, dars va yakunlash.
- `lib/pages/tools.dart`: tahlilchi, tarjima, uch bosqichli CV.
- `lib/pages/media_profile.dart`: media, saqlanganlar, hamjamiyat, profil, portfolio va reyting.
- `assets/fonts`: Roboto shriftlari va litsenziya.
- `test/widget_test.dart`: navigatsiya, kiritish tekshiruvi, CV, saqlash va moslashuvchan joylashuv testlari.
- `docs/home-preview.png`: widget sinovida olingan bosh sahifa ko‘rinishi.

## Demo chegaralari

Dars yakunlash, profil tahriri, saqlangan materiallar va muhokama javoblari faqat xotirada saqlanadi. AI natijalari va tarjima namunaviy, kiritilgan matn haqiqiy xizmatga yuborilmaydi. PDF, xarid va tadbir ro‘yxatdan o‘tish tugmalari demo xabari chiqaradi. Reyting namunaviy va haqiqiy foydalanuvchi ballarini hisoblamaydi.

Rasmlardagi ranglar va kartalar Flutter widgetlari bilan qayta yaratilgan. Tayyor ekran rasmlari fon sifatida ishlatilmagan. Fotosuratlar o‘rnida hozir mavzuga mos ikonalar bor.
