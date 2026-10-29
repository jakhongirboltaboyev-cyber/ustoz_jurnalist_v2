# Suflyor — lokal matn va ixtiyoriy audio

Sana: 2026-10-29. Ishchi branch: `feat/suflyor-20261029_011335`.
Boshlanishdagi Git holati toza, HEAD `496b3a3` edi.
Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/suflyor_20261029_011335/`.
Git bundle tekshirildi, tracked source arxivi va SHA-256 manifest saqlandi.
Ignored maxfiy konfiguratsiyalar va qurilma ma’lumotlari o‘zgartirilmadi.

## Funksiya

Bosh sahifa → mavjud Ustaxona → Suflyor. Papka/ranglar/ikonkalarga o‘zgartirish yo‘q.
Matn Unicode grapheme hisobida 2000 belgi, bo‘sh matnda boshlash bloklangan.
Joylashtirish faqat foydalanuvchi tugmasi bilan clipboard’dan oladi. Matn editorida
tezlik, shrift, to‘rt harakat yo‘nalishi va uchta yuqori kontrastli tema tanlanadi.
To‘liq ekran matnning mavjud viewport’iga mos shrift limitini qo‘llaydi.
Horizontal harakatda qator ajratkichlari faqat displey uchun bo‘shliqqa aylanadi;
editor matni o‘zgarmaydi. Vertikal harakatda paragraflar saqlanadi.

Harakat Flutter Ticker va haqiqiy frame davomiyligiga asoslanadi, uzun pauza
kadridagi delta 100 ms bilan cheklanadi. Pause/play, ±10 px/s, ±5 soniya pozitsiya,
qo‘lda tortish va shrift o‘zgartirish bor. Audio holati matn harakatidan alohida.
OS fon holatida matn pauzalanadi; qaytganda o‘z-o‘zidan ijro boshlanmaydi.
Faqat suflyor oynasida wakelock so‘raladi, chiqish/fon holatida qo‘yib yuboriladi.
Muvaffaqiyatsiz wakelock UI’da ochiq xabar qilinadi. Orientatsiya qulflanmaydi.

## Audio va saqlash

Mikrofon Permission API faqat qizil yozish tugmasida chaqiriladi. Ekran/editor
initsializatsiyasi va yozuvlar ro‘yxati mikrofonni ochmaydi. Android’da qurilma
Opus encoder’ni qo‘llasa OGG/Opus, aks holda AAC/M4A tanlanadi. iOS’da AAC/M4A:
iOS Opus varianti CAF konteyneri bo‘lishi mumkin, unga `.ogg` nom berilmaydi.
Konteyner headerlari tekshiriladi: OggS + OpusHead yoki MP4 ftyp. Mos kelmasa
asl fayl saqlanib qoladi va xato ko‘rsatiladi. Nomdagi noto‘g‘ri kengaytma haqiqiy
formatga moslashtiriladi. Fayl nomi path traversal belgilaridan tozalanadi.

Yozish boshlanishidanoq fayl app documents ichidagi `suflyor/recordings/`ga
joylanadi; vaqtinchalik cache asosiy nusxa emas. Stop’dan keyin JSON metadata
atomik rename bilan yoziladi. Process uzilsa metadata’siz qolgan fayllar keyingi
kirishda “Tiklangan yozuv” sifatida topiladi. Buzilgan/to‘liq bo‘lmagan faylni
har doim tiklash kafolatlanmaydi, biroq dastur uni avtomatik o‘chirmaydi.
Ilovani/uning storage’ini o‘chirish audio nusxasini ham o‘chirishi mumkin;
foydalanuvchiga tashqi joyga eksport qilish eslatiladi.

10 daqiqa chegarasi monotonic Stopwatch bilan 100 ms davrda tekshiriladi.
Limitda stop avtomatik chaqiriladi; parallel stop so‘rovlari bitta operatsiyaga
birlashtiriladi. OS/encoder yakunlash va scheduler kechikishi sabab bu sample-aniq
600.000 soniyalik audio kesish tizimi emas. VM/OS nosozligi yoki stop xatosida
qat’iy apparat-level davomiylik kafolati berilmaydi; xato ochiq ko‘rsatiladi.
Normal app lifecycle’da inactive/background yozuvni to‘xtatib saqlaydi. Background
service va yashirin davomli mikrofon ishlatilmaydi.

Faol yozuvdan chiqishda saqlab to‘xtatish yoki oynada qolish tasdiqlanadi.
Lokal kutubxonada tinglash/to‘xtatish, nomlash, tizim save-file dialogi va native
share sheet bor. Ulashish faqat foydalanuvchi tugmasi bilan; serverga yuklash yoki
avtomatik Telegram yuborish yo‘q. Share sheet mavjud ilovalarga bog‘liq.

## Platforma chegaralari

Android va iOS — audio funksiyalari maqsadli platformalar. Brauzerda matn
suflyori ishlaydi, audio tugmasi o‘chiq va sababi UI’da ko‘rsatiladi. Brauzer uchun
ishonchli doimiy audio storage/recovery bu bosqichda yaratilmagan. Desktop audio
yozish ham yoqilmagan. To‘liq Xcode topilmagan; iOS device/simulator build va
mikrofonning amaliy sinovi bajarilgan deb ko‘rsatilmaydi. iOS 15 target, mikrofon
usage description, paketlarning iOS talablari va plist sintaksisi tekshirildi.

5 ta bevosita paket zarur vazifalar uchun qo‘shildi: record, audioplayers,
file_picker, share_plus, wakelock_plus. Boshqa autentifikatsiya yoki server paketi
qo‘shilmadi, mavjud paketlarning versiyalarini maqsadli yangilash qilinmadi.
Backend, PostgreSQL/Neon, Google Sign-In, bildirishnomalar, kurslar, birinchi dars,
Notiqlik, profilga audio yuborish va AI yadro bilan bog‘lanish yo‘q.

## Avtomatik natijalar

`flutter analyze` — No issues found. To‘liq `flutter test` — **201/201**.
Yangi Suflyor testlari 30 ta, mavjud Ustaxona testi yangi editor navigatsiyasiga
moslashtirildi. To‘rt yo‘nalish, framerate/pause/seek/drag, recording mustaqilligi,
permission denial, permission-dialog lifecycle, iOS/Android codec fallback,
10-daqiqa (tezlashtirilgan test clock), fon/stop xatosi, qayta ochish/recovery,
nom/extension, export/share chaqiruvlari, faol yozuvdan chiqish tasdig‘i, wake
release va 320/390/768 px + landscape, 1×/2× text scale tekshirildi.
OS picker/share/recorder testlarda fakes bilan ajratilgan; bu o‘z-o‘zidan native
mikrofon yoki tashqi recipientga real yuborish sinovi degani emas.

## Manbalar

- https://pub.dev/packages/record — codec/platform jadvali, iOS Opus/CAF eslatmasi.
- https://pub.dev/documentation/record/latest/record/AudioEncoder.html
- https://pub.dev/packages/share_plus — native share, iPad anchor, file names.
- https://pub.dev/packages/file_picker — native save-file API.
- https://pub.dev/packages/wakelock_plus — faqat faol ekranda screen wake lock.


## Device runner bo‘yicha muhim qayd

Birinchi native integration urinishida harakat tekshiruvi test binding birinchi
kadriga oid nol-delta bilan to‘xtadi. Flutter SDK device runner’ining standart
`--uninstall` cleanup’i sinovdan keyin app’ni test emulyatoridan olib tashladi.
Emulyatordagi avvalgi app-local ma’lumotlar saqlangan deb kafolatlanmaydi.
Bu ishlab turgan backend, Neon, MacBook manba fayllari yoki jismoniy telefonni
qamramaydi. Faqat source/Git zaxirasi mavjud, bu qurilma storage backup’i emas.
Keyingi sinovlar majburiy `--no-uninstall` bilan bajariladi. Normal app APK testdan
keyin qayta o‘rnatiladi. Kadr siyosati native testda fullyLive qilib belgilanadi;
production ticker uchun oldindan o‘tgan unit/widget testlari saqlanadi.

## Yakuniy build va haqiqiy Android holati

Yakuniy `flutter analyze`: No issues found. To‘liq unit/widget suite 201/201.
SDK `integration_test` faqat dev dependency sifatida qo‘shildi.
Android debug APK yig‘ildi. Yakuniy Web release alohida vaqtinchalik manba
nusxasida muvaffaqiyatli yig‘ildi; ishlab turgan lokal server build/web’iga tegilmadi.
iOS real build bajarilmadi (to‘liq Xcode yo‘q).

API 36 emulyatorda haqiqiy Home → Ustaxona → Suflyor kirishi, to‘rt yo‘nalishda
harakat, pause, tezlik/seek va wake lock tekshiruvlari o‘tdi. Matn va to‘liq ekran
skrinshotlari native integratsiya runner tomonidan olingan bo‘lsa-da, emulyator
yopilgandan keyin ularning app-private fayllarini host’ga olish imkoni bo‘lmadi.
Host’da oldin saqlangan haqiqiy editor rasmi: `docs/screenshots/teleprompter/android-setup.png`. Emulyator Wi-Fi va mobile
data o‘chirilgan holda bu tekshiruvlar bajarildi.

Native audio tekshiruvi to‘liq O‘TMADI: bir urinish mikrofon permission dialogida
emulyator ANR holati sabab kutish chegarasiga yetdi; keyingi urinishda to‘rt
harakat testi yana o‘tdi, lekin mikrofon bosqichida emulyator jarayoni butunlay
yopilib ADB uzildi. Shuning uchun real audio yozish/tinglash, OS save picker,
share sheet va Android’da audio bilan qayta ochish hali tasdiqlanmagan.
Integration test manbasi saqlandi; qayta bajarishda doimo `--no-uninstall` kerak.
10 daqiqa chegarasi tezlashtirilgan unit clock’da sinalgan; real 10 daqiqalik
yozuv bajarilmagan. Audio unit testlari native qurilma sinovining o‘rnini bosmaydi.

`.env`, `telegram.env`, `run.py`, `telegram_bot.py` oldingi himoya manifestidagi
SHA-256 bilan bir xil. Backend va umumiy Ustaxona/kurs/CV kodi o‘zgarmagan.
Commit/push yoki tashqi deploy bajarilmadi.

Sinovdan so‘ng emulyator qayta yuklandi (wipe-data ishlatilmadi), oddiy
`lib/main.dart` Android APK qayta yig‘ilib `adb install -r` Success bilan
o‘rnatildi. Emulator Wi-Fi va mobile data dastlabki enabled holatiga qaytarildi.
APK: `build/app/outputs/flutter-apk/app-debug.apk`.
