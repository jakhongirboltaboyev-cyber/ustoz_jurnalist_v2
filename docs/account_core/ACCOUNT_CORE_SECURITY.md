# Account Core 1A xavfsizlik holati

Google verifier imzo, auditoriya, issuer, amal muddati va subjectni tekshiradi. Lokal akkaunt UUID e’lon qilishdan oldin server account UUID va identity provayderi mos bo‘lishi kerak. Qisman login nosozligida yangi browser/native sessiyani bekor qilishga urinish bor. Owner grant rad etilishi va birinchi login DB rollback testi sintetik credential bilan tekshirildi.

Web token RAM’da. Native secure storage ishlatadi. Web offline logout lokal hisobni yopadi. Revocation tasdiqlanmasa, server tokeni muddati tugaguncha yaroqli qolishi mumkin. Browser deletion origin, HttpOnly cookie, nonce va bir martalik challenge ishlatadi. Challenge bitta jarayon xotirasida, restartdan so‘ng qayta boshlanadi.

Qolgan xavflar: native qurilmada login bekor qilish va secure storage sinovlari, bir xil UUID’li turli API muhitlarining lokal storage migratsiyasi, provider va backend timeout telemetriyasi, autentifikatsiya rate-limit dalili, dependency zaifliklari bo‘yicha to‘liq tekshiruv, haqiqiy Google va PostgreSQL regressiyasi.

Manbalar: [OWASP Session Management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [OWASP Logout Testing](https://owasp.org/www-project-web-security-testing-guide/v42/4-Web_Application_Security_Testing/06-Session_Management_Testing/06-Testing_for_Logout_Functionality), [Google Sign-In 7.2.0](https://pub.dev/packages/google_sign_in/versions/7.2.0), [Flutter Secure Storage 11.2.0](https://pub.dev/packages/flutter_secure_storage/versions/11.2.0).

Local `backend.run` cloud schema bilan moslikni tekshiradi. Same-origin brauzer deletion router’i amaldagi cloud factory orqali origin bilan ulanadi. Mahalliy runner orqali static sahifani ochish cloud deletion integratsiyasini tasdiqlamaydi. Test suite ushbu marshrutni cloud factory va vaqtinchalik test bazasi bilan tekshiradi.

## Mustaqil qayta ko‘rik

| Savol | Joriy xulosa |
|---|---|
| Noto‘g‘ri akkaunt ochilishi | `_acceptSession` va Web `_login` server account UUID va identity provayderini solishtiradi. UUID bir xil bo‘lgan turli backend muhitlarida eski repository namespace migratsiyasi qolgan. |
| Stale callback | Login operation egasi almashtirilganida nashr rad etiladi. Sync va account refresh token/UUID’ni tekshiradi. Boshqa async amallarning barcha callback amallari uchun to‘liq fault matrix ochiq. |
| Mutatsiya takrorlanishi | Asl kechikkan payload revision bilan rad etiladi. Oxirgi ID va digest saqlanadi. Avvalgi ID joriy revision bilan qayta yuborilsa, durable tarix orqali aniqlash yo‘q. |
| Lokal ma’lumot yo‘qolishi | Sync zaxira va tanlovga tayangan. Normal logout qoralamani o‘chirmaydi. Saqlash o‘rtasida process kill va eski build’dan update dalili ochiq. |
| Credential boshqa backend’ga ketishi | API HTTPS talab qiladi va redirect’ni o‘chiradi. Native saqlangan credential API manzili bilan bog‘langan. Imzolangan build’dagi haqiqiy config auditining qurilma qismi ochiq. |
| Oddiy akkaunt vakolati | Server owner Google subject va rol yozuviga qaraydi. Samarasiz grant rad etiladi. Snapshot DB role jadvalini o‘zgartirmaydi. |
| Logoutdan keyingi qayta ochilish | Server revoke idempotent. Web RAM sessiyasi tozalanadi. Offline revoke tasdiqlanmasa server sessiyasi amal muddati tugaguncha qolishi mumkin. Native navbatdagi revocation va process kill birgalikda qurilmada tekshirilmagan. |
| Migratsiya zarar xavfi | Yangi revision yo‘q. Lokal runner avtomatik create_all orqali schema yaratmaydi. Haqiqiy PostgreSQL upgrade/restore sinovi talab qilinadi. |
| Test bilan real build tafovuti | Provider test credentiallari sintetik. Real Android, iOS, Google Console va cross-client natijalari ochiq. |
| Suflyor regressiyasi | Android 16 emulatorida to‘rt yo‘nalish, RECORD_AUDIO ruxsati, 46,783–46,941 bayt oralig‘idagi OGG yozuvi, qayta ijro, Downloads eksporti va share sheet tasdiqlandi. Physical device hamda oldingi versiyadan update ochiq. |
