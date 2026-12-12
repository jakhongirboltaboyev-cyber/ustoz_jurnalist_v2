# Account Core 1A xavfsizlik holati

Google verifier imzo, auditoriya, issuer, amal muddati va subjectni tekshiradi. Lokal akkaunt UUID e’lon qilishdan oldin server account UUID va identity provayderi mos bo‘lishi kerak. Qisman login nosozligida yangi browser/native sessiyani bekor qilishga urinish bor. Owner grant rad etilishi va birinchi login DB rollback testi sintetik credential bilan tekshirildi.

Web token RAM’da. Native secure storage ishlatadi. Web offline logout lokal hisobni yopadi. Revocation tasdiqlanmasa, server tokeni muddati tugaguncha yaroqli qolishi mumkin. Browser deletion origin, HttpOnly cookie, nonce va bir martalik challenge ishlatadi. Challenge bitta jarayon xotirasida, restartdan so‘ng qayta boshlanadi.

Qolgan xavflar: native qurilmada login bekor qilish va secure storage sinovlari, bir xil UUID’li turli API muhitlarining lokal storage migratsiyasi, provider va backend timeout telemetriyasi, autentifikatsiya rate-limit dalili, dependency zaifliklari bo‘yicha to‘liq tekshiruv, haqiqiy Google va PostgreSQL regressiyasi.

Manbalar: [OWASP Session Management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [OWASP Logout Testing](https://owasp.org/www-project-web-security-testing-guide/v42/4-Web_Application_Security_Testing/06-Session_Management_Testing/06-Testing_for_Logout_Functionality), [Google Sign-In 7.2.0](https://pub.dev/packages/google_sign_in/versions/7.2.0), [Flutter Secure Storage 11.2.0](https://pub.dev/packages/flutter_secure_storage/versions/11.2.0).
