# Maqola — jonli release

2026-11-06. Render qayd etgan tugash: 16:58:01 (Asia/Tashkent).

- Commit: `291c5280934e84713c024d9cb34d190b2ac1d19a`.
- Ishchi branch: `feat/maqola-eight-lessons-20261106`.
- Mavjud Render branch: `feat/home-feed-promo-20261104` (8444929 → 291c528 fast-forward). Git tarixi saqlandi; force push ishlatilmadi.
- GitHub CI: [ishchi branch](https://github.com/jakhongirboltaboyev-cyber/ustoz_jurnalist_v2/actions/runs/42213220162) va [deployment branch](https://github.com/jakhongirboltaboyev-cyber/ustoz_jurnalist_v2/actions/runs/42213223644) — success, backend va Docker build.
- Render deploy: `dep-dbms0o6i0phs73cmjnv0`, **Live**, aynan tasdiqlangan commit.
- Ilova: https://ustoz-jurnalist-v2.onrender.com

## Natija

`Kurslar → Jurnalistika — ilk qadam → Maqola yozish` ichida 8 dars; 3-darsda ketma-ket Lid mashqi. 2-dars oddiy maqola bo‘lib qoldi. Eski progress va namunaviy mashg‘ulotlar saqlandi. Batafsil o‘zgarishlar: `REPORT.md`.

Pushdan oldin 63 commit fayli maxfiy lokal qiymatlar va private-key/token shakllariga qayta tekshirildi — PASS. Maxfiy fayllar, zaxira va APK Git’ga kiritilmadi.

Deploydan keyin `/ready`, `/`, `/main.dart.js` — HTTP 200. Compiled bundle ichida yangi Maqola va mavjud Reportaj registrlari bor. 12 Maqola + 17 Reportaj asseti serverdan qayta olinib, lokal asl nusxalar bilan SHA-256 orqali tekshirildi: **29/29 mos**. Startup complete bor; tekshirilgan 13 runtime logda ERROR/Traceback/database unavailable/migrations required va Running upgrade/downgrade belgisi topilmadi.

Bu deployda environment qiymatlari, Telegram bot konfiguratsiyasi, Neon sxemasi/ma’lumotlari, lokal server va Cloudflare tunnelni o‘zgartirish amali bajarilmadi. Oldin tasdiqlangan `RUN_CLOUD_MIGRATIONS=0` saqlandi; yangi migratsiya yo‘q. Auto Deploy o‘chiq qoldi.

## Sinov va cheklovlar

- 380 Flutter testi (49 ta yangi Maqola testi), 146 backend testi — PASS.
- Analyze, release Web build, Android debug APK yig‘ilishi — PASS.
- Mobil 320/768 px va 200% matn; Lidning 27 kombinatsiyasi, qayta urinish, aniq natija, saqlash, eski progress va CV saqlanishi — PASS.
- 390/1280 px haqiqiy Flutter render skrinshotlari `screenshots/`da.
- Android/iOS qurilmada va haqiqiy Telegram/brauzer ichidagi UI sinovi tasdiqlanmagan. Android qurilma ulanmagan, Xcode/simctl yo‘q; CUA browser access host mavjud emas. Serverdagi HTTP/hash tekshiruvi Telegram UX testi sifatida ko‘rsatilmaydi.

`LIVE_VERIFICATION.json` — jonli tekshiruv dalili. `REPORT.md` va `verification.json` — commit oldidagi lokal preflight; ulardagi production_deployed=false o‘sha bosqichni bildiradi. Ushbu yakuniy rollout yozuvlari lokal hujjatlar, deploy qilingan kodni o‘zgartirmadi va yangi commit yaratilmagan.
