# Qabul qilish va regressiya sinovlari

## Media va kontent
- Faqat 6 ta PNG, SHA256 manifest bilan mos, tasvirlar byte-to-byte bir xil.
- Birinchi dars video manzil aniq `https://youtu.be/LkTNu_aWsMc`.
- Mashq 1..5 rasmlar mos; 3-mashq yopiq og‘iz, 5-mashq jag‘.
- Lesson count 5; fon, logo, slogan va pastki navigatsiya saqlangan.
- 3-dars 17 mashq; har satr to‘liq, 6/7/12/13/16 qatorlari yo‘qolmagan. `BE-PI` saqlangan.
- Gap bo‘laklash va Qisqartma data Unicode to‘g‘ri (Oʻ, o‘).

## Nafas
- 8 sec olish, 5 chiqarish; sikl 13 sec; pause/resume timer drift yo‘q; background life-cycle safe.
- Animatsiya nafas holatiga mos, progress soxta qo‘shilmaydi.

## Suflyor
- Matn 2000 belgidan oshmaydi, nusxa joylashtirish chegara ishlaydi.
- 4 yo‘nalish, shrift va speed, pause, manual drag/oldinga ortga.
- Record bosilmaguncha mikrofonga access yo‘q, audio max 10 min.
- Rad etilgan mic permission: text-only ishlaydi; recording graceful fail.
- Real formatni test (Android/iOS); `.ogg` nomli noto‘g‘ri kodek bo‘lmasin.
- Playback, share sheet, app lifecycle/phone call interruption, save before exit.
- Oddiy audio hech qachon baseline audio sifatida belgilanmaydi.

## Ekotizim
- Baseline saqlanib Notiqlik ochiladi, ammo davom etish optional.
- 2 reminder/day permission bilan; timezone, offline, restart; 30 kun AND 5 lessons trigger.
- Avval/final audio solishtirish muddatdan oldin chiqmaydi.
- 60 mashq threshold foydalanuvchi tasdiqlamaguncha qattiq lock emas.
- Logout/guest linking baseline privacy, delete-my-data.
- `flutter analyze`, `flutter test`, Android emulator/device, iOS faqat mos muhitda. Natijani soxtalashtirma.
