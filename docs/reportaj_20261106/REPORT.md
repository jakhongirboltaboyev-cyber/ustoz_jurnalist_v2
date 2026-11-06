# Reportaj — 9 dars integratsiyasi (2026-11-06)

Manba: foydalanuvchi yuborgan `Ustoz_Jurnalist_REPORTAJ_9_DARS_EKOTIZIM_CODEX.zip`.
Git boshlang‘ich holati: `4352c21cacf53aebda79448938d4ca9afcd776e1`.
Branch: `feat/reportaj-nine-lessons-20261106`.

## Saqlash va manba yaxlitligi

Zaxira: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/reportaj_20261106_120332/project.tar.gz`.
Arxiv `.git`, maxfiy lokal konfiguratsiya va mavjud kuzatilmagan fayllarni ham saqlaydi; qayta hosil qilinadigan build/SDK keshlar kiritilmagan. Arxivga yozilgan har bir fayl SHA-256 bilan qayta o‘qib tekshirilgan. Zaxira Git’dan tashqarida, arxiv huquqi 0600.

ZIP CRC, 16 SHA256SUMS yozuvi va xavfsiz nisbiy yo‘llar tekshirildi. 17 ta manba fayl `assets/reportaj/`ga baytma-bayt aynan nusxalandi; release Web build ichidagi 17 fayl ham manba bilan teng. Alohida LICENSE fayli yo‘q; paket o‘quv matnlari va foydalanuvchi taqdim etgan rasmlardan iborat. YouTube videolari nusxalanmagan/yuklab olinmagan. Havolalarning rasmiy YouTube oEmbed metadata so‘rovi ikkisi uchun ham HTTP 200 qaytardi; bu videoni to‘liq tomosha qilish sinovi degani emas.

## Mavjud joy va navigatsiya

`Kurslar → Jurnalistika — ilk qadam → Reportyorlik` endi yagona Reportaj modulidir. 9 maqola ZIP tartibida. 8–9 qisqa mualliflik materiali ekani ochiq ko‘rsatiladi. Yangi test yoki viktorina yaratilmagan.

Oldingi uchta namunaviy Reportyorlik mashg‘uloti shu moduldagi yig‘iluvchi bo‘limda saqlandi. Ularning progress identifikatorlari o‘zgarmadi. Yangi identifikatorlar `reportaj:<slug>` shaklida; faqat «O‘qib bo‘ldim» tugmasi mavjud DemoState.complete/flush mexanizmi bilan progress yozadi. Sahifa ochilishi yakunlash hisoblanmaydi. Mavjud Journey ko‘prigi lesson_started/lesson_completed hodisalarini qayd etadi; maqola matni yadro tarixiga kiritilmaydi. CV ballari berilmaydi: mavjud potensial rating hodisasining points qiymati null bo‘lib qoladi.

1-dars: Doniyor karikaturasi + maqola + `NKJk3tCVvUs` YouTube havolasi.
5-dars: Voks-pop maqolasi + `UryulxsS1po` havolasi.
6-dars: sinopsis rasmini bosish yoki «Rasmni kattalashtirish» orqali InteractiveViewer (0.5–6x).
Videolar mavjud tekshiriladigan tashqi ochish yordamchisi orqali ochiladi; offline/xato xabari bor. Matn va rasmlar offline.

## Bosh sahifa parchasi

Mavjud vertikal lentaning dastlabki to‘rtta kartasi (promo, kunlik test, CV, kunlik jurnalist) o‘z tartibida qoldi. Keyingi joyda faqat **bitta** Reportaj parchasi: birinchi o‘qilmagan maqola; barchasi o‘qilgach, mahalliy kalendar kuni bo‘yicha bitta takrorlash parchasi. Qolgan eski 30 ta karta o‘zaro tartibi va manbalari bilan aynan saqlanadi (jami 31 ta ko‘rinadigan karta).

9 parcha katalogda mavjud, bir vaqtda 9 ta reklama chiqmaydi. CTA tegishli yagona Reportaj maqolasini ochadi; noma’lum Reportaj ID kurs ro‘yxatiga qaytadi. Orqaga qaytishda PageController joyi saqlanadi. `manifest.json` va `feed_snippets.json`ga keyingi dars qo‘shilgach `python3 scripts/generate_reportaj_registry.py` orqali typed registr qayta hosil qilinadi; yangi widget/switch talab qilinmaydi. `--check` testda metadata mosligini tekshiradi.

## Tekshiruvlar

- `flutter analyze`: No issues found.
- `flutter test`: **331 passed** (17 ta maxsus Reportaj testi shu jumlada).
- Release Web build: muvaffaqiyatli; alohida `/private/tmp/ustoz-reportaj-web`, lokal server buildiga tegilmadi.
- `scripts/prepare_web_release.py`: xavfsiz mavjud worker/bootstrap siyosati saqlandi.
- `pytest backend/tests`: **146 passed**, 1 mavjud Starlette/httpx deprecation ogohlantirishi.
- Mobil 320 va 768 kengliklarda 200% shrift, 1/5/6/8/9 maqolalar, rasm zoom, video offline/xato, aniq CTA/back va diskka yozish/qayta tiklash sinovlari o‘tdi.
- 50 himoyalangan eski Esse/Suhbat/Account/asset fayli boshlang‘ich zaxiraga hash orqali teng. Faqat `courses.dart`da Reportyorlik yo‘li va umumiy progress soniga yangi maqolalar ulanishi o‘zgardi; himoya manifestida faqat shu fayl hashi yangilandi.
- Android build muvaffaqiyatli, test APK emulyatorga o‘rnatildi. Qurilma testi hali PASS emas: API 36 emulyatorida Android tizimi qayta qulab, `DeadSystemException` va `Can't find service: package` qaytdi. Buni ilova funksiyasi ishladi deb ko‘rsatmaymiz.
- iOS qurilma sinovi bajarilmadi: faqat CommandLineTools bor, Xcode/simctl yo‘q.
- Jonli Telegram UX hali tekshirilmagan. CUA brauzer hosti mavjud emas; bu cheklov aylanib o‘tilmadi.

## Vizual dalillar

`screenshots/390-*.png` va `1280-*.png`: haqiqiy Flutter renderer tasvirlari, production Telegram/Web screenshot deb da’vo qilinmaydi. Kurs ro‘yxati, 1/5/6 maqolalar, 5-dars video kartasi, sinopsis zoom, lenta parchasi va parcha orqali ochilgan maqola. Izolyatsiyalangan widget sahifalari ishlatilgan; production akkaunt yoki soxta foydalanuvchi natijalari yaratilmagan.

## O‘zgarmagan xizmatlar

Backend kodi, Neon sxemasi/ma’lumotlari, Google OAuth, Telegram bot konfiguratsiyasi, lokal server, Cloudflare tunnel, to‘lov va akkaunt tizimlariga tegilmadi. Dizayn, pastki navigatsiya, yangi Abituriyent/Esse/Suhbat/40 savol, 10 jurnalist, CV va kunlik test saqlandi. Oldingi eski abituriyent ball kartasi qayta qo‘shilmadi.

GitHub/Render nashri holati yakuniy topshirish hisobotida alohida qayd etiladi; lokal build muvaffaqiyati production deploy yoki Telegram UX tasdig‘i hisoblanmaydi.
