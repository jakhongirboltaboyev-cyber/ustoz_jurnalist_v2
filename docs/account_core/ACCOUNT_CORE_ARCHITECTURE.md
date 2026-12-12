# Account Core 1A arxitekturasi

Flutter OAuth credentialini HTTPS orqali FastAPI’ga uzatadi. Server Google ID tokenini kutubxona orqali tasdiqlaydi. `provider + subject` unikal, ichki UUID shu identity orqali topiladi. Birinchi login identity, profil, sync yozuvi va sessiyani bitta tranzaksiyada saqlaydi. Sessiya tokenining xeshi bazada, tokenning o‘zi native secure storage yoki Web RAM’da turadi.

Qabul qilinayotgan sessiya avval account UUID, active status, identity va repository bilan tekshiriladi. Keyin joriy controller holatiga e’lon qilinadi. Native restore ham server tekshiruvidan o‘tadi. Hozir serverga ulana olmagan sovuq start mehmon holatiga qaytadi. Egaga tegishli offlineUnverified rejimi qolgan ish.

`/v1/sync` foydalanuvchini bearer sessiyadan aniqlaydi. Revision va mutation ID yozuv bloklangan holda tekshiriladi. Snapshot va proyeksiyalar atomik yoziladi. Oxirgi bir xil mutation qayta ishlatilganda shu revision qaytadi. Undan eski asl request o‘z revisioni bilan kelganda 409 qaytadi. Tarixiy ID yangi revision bilan qayta yuborilsa, oxirgi IDdan tashqari server uni avvalgi ID sifatida taniy olmaydi.

Server role filtri tasdiqlangan Google egasi bilan cheklangan. Owner bo‘lmagan foydalanuvchiga admin rol grant qilish 403 qaytaradi. Lokal runner cloud schema readiness tekshiruvini startup’da ishlatadi. Migratsiyani operator test bazasida alohida bajaradi.

Manbalar: [Google Android](https://developers.google.com/identity/sign-in/android/backend-auth), [Google Web](https://developers.google.com/identity/sign-in/web/backend-auth), [Google iOS](https://developers.google.com/identity/sign-in/ios/backend-auth), [Google OIDC](https://developers.google.com/identity/openid-connect/openid-connect), [SQLAlchemy tranzaksiyalari](https://docs.sqlalchemy.org/en/20/orm/session_transaction.html), [Alembic](https://alembic.sqlalchemy.org/en/latest/tutorial.html).
