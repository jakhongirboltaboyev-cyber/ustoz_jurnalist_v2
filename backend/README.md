# Ustoz xususiy akkaunt serveri

FastAPI + SQLAlchemy + PostgreSQL. `requirements.lock.txt` tekshirilgan runtime versiyalarini saqlaydi. Parollar `.env`da, Gitda emas. Alohida PostgreSQL roli superuser emas. Sessiya tokenining faqat SHA-256 xeshi bazada, tasodifiy asl token telefonning himoyalangan xotirasida. ID-token serverda Google rasmiy kutubxonasi bilan imzo/aud/iss/exp/sub bo‘yicha tekshiriladi. Email akkaunt kaliti emas.

`python -m backend.run` — faqat localhost HTTPS, access log yo‘q, proxy headerlarga ishonmaydi. Production/public tayyor deb hisoblanmaydi: rate limiting, monitoring, recovery, schema migrations, TLS/DNS, security audit va backup retention alohida tekshirilishi kerak. ID-token kalitlari/certifikati dastlab Google bilan tarmoq tekshiruvini talab qiladi.

API: `/health`, `POST /v1/auth/google`, `POST /v1/auth/logout`, `GET/PUT /v1/me/nickname` (faqat PUT), `GET/DELETE /v1/me`, `GET/PUT /v1/sync`. Barcha xususiy amallar HTTPS va server sessiyasini talab qiladi. Client yuborgan user_id ownership sifatida ishlatilmaydi. Jadvallar: users, auth_identities, profiles, cv_data, learning_progress, test_results, sync_records, user_sessions.

Bitta so‘rov 4MB gacha. Revision konflikti 409. Bir xil oxirgi mutation qayta yuborilsa o‘sha revision qaytadi. Eski qayta yuborish revision bilan rad qilinadi; natijalar append qilinmaydi. Butun snapshot atomar tranzaksiyada saqlanadi. Server CV reytingini tasdiqlamaydi yoki yangisini hisoblamaydi. Yangi schema uchun create_all o‘rniga tekshirilgan migratsiya kerak; hozir faqat v1 boshlang‘ich schema.

Sinovlar: `python -m pytest backend/tests -q`. Odatda ajratilgan SQLite testdouble; `ACCOUNT_TEST_DATABASE_URL` `_test` bilan tugagan alohida PostgreSQL bazasiga berilsa haqiqiy PostgreSQL testi. Test bazasidagi jadvallar har fixtureda tozalanadi; ishlab turgan bazani aslo bermang. Test Google tekshiruvchisi faqat kod orqali test factoryga uzatiladi, production env bilan yoqilmaydi.

Zaxira: `backend/.venv/bin/python backend/backup.py backup /private/backup.dump`. Mavjud fayl ustiga yozilmaydi. Tiklash: avval hozirgi bazani zaxiralab, `... backup.py restore /private/backup.dump --confirm-replace`. `pg_restore` transaction ishlatadi. Parollar argv yoki chatga chiqmaydi. Dumpda shaxsiy ma’lumot bor — Gitga kiritmang.

MacBook fon xizmatlari: `~/Library/LaunchAgents/local.ustozjurnalist.postgres.plist` va `local.ustozjurnalist.backend.plist`. Xususiy ma’lumotlar `~/Library/Application Support/UstozJurnalistServer`da. To‘xtatish: `launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/<label>.plist`. Qayta yoqish `launchctl bootstrap gui/$(id -u) <plist>`. Ushbu buyruqlar bazani o‘chirmaydi.

Ommaviy serverga chiqish yo‘q; HTTP tokenlar yo‘q; PostgreSQL internetga ochilmaydi. Google OAuth hali egasi tomonidan yaratilishi kerak. To‘liq yo‘riqnoma docs/accounts/GOOGLE_SETUP.md.
