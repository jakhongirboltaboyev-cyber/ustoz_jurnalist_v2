# Reportaj — jonli deploy natijasi

2026-11-06. Render qayd etgan tugash vaqti: 13:18:05 (Asia/Tashkent).

- Commit: `8444929af4ac1385b96417453270f6e33e35155d`.
- Ishchi branch: `feat/reportaj-nine-lessons-20261106`.
- Mavjud deployment branch saqlandi: `feat/home-feed-promo-20261104`; 4352c21 → 8444929 fast-forward, force push yo‘q.
- GitHub CI: [Reportaj branch](https://github.com/jakhongirboltaboyev-cyber/ustoz_jurnalist_v2/actions/runs/42182773275) va [deployment branch](https://github.com/jakhongirboltaboyev-cyber/ustoz_jurnalist_v2/actions/runs/42183951373) — success.
- Render deploy: `dep-dbmop2etlv9c73bjq580`, **Live**, aynan shu commit.
- Xizmat: https://ustoz-jurnalist-v2.onrender.com

Foydalanuvchining alohida tasdig‘idan keyin faqat `RUN_CLOUD_MIGRATIONS=0` merge usulida saqlandi. Boshqa environment qiymatlari almashtirilmadi. Ulangan Render vositasi shu yangilashdan keyin o‘zi deploy yaratdi; takroriy trigger yuborilmadi. Auto Deploy o‘chiq qoldi. Neon migratsiyasi, Telegram bot sozlamalari, lokal server va tunnelga tegilmadi.

Jonli tekshiruv: `/ready`, `/`, `/main.dart.js` — HTTP 200. Compiled bundle ichida Reportaj registri mavjud. 17 ta manba asseti serverdan qayta olinib, lokal paket bilan SHA-256 orqali aynanligi tekshirildi. Runtime loglarida Application startup complete bor, tekshirilgan 17 logda ERROR/Traceback/database unavailable/migrations required ko‘rsatkichlari topilmadi.

Bu server va nashr qilingan kontent tekshiruvidir. Telegram ichidagi haqiqiy bosish/YouTube ochilishi hali tasdiqlanmagan: CUA brauzer hosti mavjud emas, native Telegram boshqaruvi ham davom ettirishga yo‘l bermagan. Android qurilma sinovi emulyator tizimi qulagani sabab yakunlanmagan; iOS Xcode/simctl mavjud emas. Oldingi 331 Flutter testi, 146 backend testi va Web release build muvaffaqiyatli.

To‘liq mashina o‘qiydigan dalil: `LIVE_VERIFICATION.json`. Ushbu rollout hisobotlari lokal hujjatlardir; deploy qilingan kodni o‘zgartirish yoki yangi commit talab qilinmadi.
