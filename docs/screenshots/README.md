# Android’da haqiqiy vizual tekshiruv

2026-10-15 kuni Android 36 x86_64 virtual telefonida ilova yig‘ildi, o‘rnatildi va Flutter orqali ishga tushirildi.

AVD: `Ustoz_Jurnalist_API_36`, medium_phone, 1080 × 2400, 420 dpi.

Skrinshotlar widget-testdan emas, ishlayotgan Android emulyatoridan olindi:

- `01-home.png` — bosh sahifa.
- `02-courses.png` — kurslar.
- `03-media.png` — media markazi.
- `04-community.png` — hamjamiyat.
- `05-profile.png` — profil.

Barcha beshta menyu ochildi va ko‘rinishi tekshirildi. Ko‘rilgan ekranlarda overflow yoki Flutter xato ekrani kuzatilmadi. Ushbu tekshiruv barcha ichki funksiyalar yoki barcha Android qurilmalariga kafolat bermaydi.

## Ishlagan ishga tushirish rejimi

```sh
/Users/macbookpro/Library/Android/sdk/emulator/emulator \
  -avd Ustoz_Jurnalist_API_36 -no-snapshot -no-boot-anim \
  -gpu host -feature -Vulkan
```

Emulyator yuklangach:

```sh
cd /Users/macbookpro/Documents/ustoz_jurnalist_v2
flutter run -d emulator-5554 --disable-dds --no-enable-impeller
```

Oddiy debug ulanishida DDS `Connection refused` xatosi chiqdi. SwiftShader grafik rejimida ekran olish tiqilib qoldi. Host grafik rejimi, Vulkan o‘chirilgan holda va Flutter muqobil rendererida ilova ishladi. `--no-enable-impeller` vaqtinchalik moslik bayrog‘i; Flutter uni kelajakda olib tashlash haqida ogohlantirdi. Dastlabki ishga tushirishda skipped frames xabarlari kuzatildi; to‘liq ishlash tezligi sinovi bajarilmadi.

Chrome kerak bo‘lmadi; web platformasi qo‘shilmadi. Ilova interfeysi va funksiyalar kodi o‘zgartirilmadi.
