> Joriy yangilanish: haqiqiy Web va Android OAuth clientlari ulandi. Egasi bajaradigan test-user va Google hisobga kirish bosqichi qoldi. Tafsilot: [oauth_live/STATUS.md](oauth_live/STATUS.md). Quyidagi dastlabki hisobot tarixiy holatni ham saqlaydi.

# Google OAuth — loyiha egasi bajaradigan amallar

Hozir haqiqiy Google login **sinalmagan va yoqilmagan**. IDlar yo‘q; soxta client ID kiritilmadi.

## 1. Google Cloud

1. https://console.cloud.google.com/ da o‘z hisobingiz bilan kiring. Parolni chatga yubormang.
2. Ushbu ilova uchun loyiha yarating yoki o‘zingizning mos loyihangizni tanlang.
3. Google Auth Platform: Branding, Audience va Data Access bo‘limlarini to‘ldiring. Ilova nomi Ustoz jurnalist. Tashqi foydalanuvchilar uchun External tanlanadi. Sinov bosqichida o‘z Google hisobingizni test user sifatida qo‘shing. Nashr uchun haqiqiy privacy policy/support ma’lumotlari kerak; bu ishda ular internetga chiqarilmadi.
4. Faqat asosiy identity scopes: openid, email, profile. Contacts/Gmail/Drive yoki People API kerak emas.
5. Clients → Web application yarating. Uning Client ID qiymati backend GOOGLE_WEB_CLIENT_ID va Flutter GOOGLE_WEB_CLIENT_ID uchun bir xil bo‘ladi. Native ID-token yo‘li client secret talab qilmaydi. Web client secretni Flutterga joylamang.
6. Android client yarating. Debug package: `com.example.ustoz_jurnalist`. Quyidagi haqiqiy debug SHA-1ni kiriting. Release uchun alohida haqiqiy production application ID va signing kaliti kerak. Hozir release kaliti yo‘q; uning SHA izlari to‘qib chiqarilmadi.
7. iOS client yarating. Hozir bundle ID `com.example.ustozJurnalist`; nashr uchun o‘zingizning bundle ID kerak. Olingan haqiqiy iOS Client ID bilan `GOOGLE_IOS_CLIENT_ID='haqiqiy ID' python3 tool/configure_google_ios.py` bajariladi. Skript ID formatini tekshiradi, asl plistni zaxiralaydi va URL scheme qo‘shadi. ID yo‘q bo‘lsa hech narsani o‘zgartirmaydi.
8. IDlar — ommaviy konfiguratsiya; parol, signing store password yoki client secretni chatga yubormang.

Debug SHA-1:
`AF:CC:D0:ED:1D:56:E3:8B:97:B2:52:DF:8C:27:A4:CE:0E:28:9F:20`

Debug SHA-256:
`0C:23:C9:34:F4:35:78:91:FF:AB:DC:B9:69:74:EC:AE:1A:7D:D9:37:5E:8D:40:27:D3:8F:54:06:BC:76:A0:55`

Bu izlar joriy MacBookning debug sertifikatidan tekshirildi. Boshqa kompyuter yoki signing kalitida izlar o‘zgaradi. Android OAuth client ID Google Cloud’da package/SHA bilan ro‘yxatdan o‘tadi; Dartdagi serverClientId esa Web client ID. Firebase talab qilinmaydi.

## 2. Backend

`backend/.env` fayli private va Gitdan chiqarilgan. Undagi `GOOGLE_WEB_CLIENT_ID=` satriga haqiqiy Web client IDni yozing. Baza parolini o‘zgartirmang yoki chatga yubormang. So‘ng:

`launchctl kickstart -k gui/$(id -u)/local.ustozjurnalist.backend`

`backend/.venv/bin/python -m backend.run` lokal HTTPS runner. Fon xizmati ishlab turgan paytda ikkinchi nusxani ishga tushirmang.

## 3. Telefon va HTTPS

Hozir backend faqat 127.0.0.1:8443 da; PostgreSQL faqat 127.0.0.1:54329 da. Internetga port ochilmadi.

Android emulyatori uchun `adb reverse tcp:8443 tcp:8443` marshrut beradi, lekin sertifikat ishonchi ham alohida hal qilinishi kerak. Hozir self-signed localhost sertifikati faqat curl `--cacert` bilan tekshirildi. Flutter sertifikat tekshiruvini chetlab o‘tmaydi. `badCertificateCallback`, HTTP yoki `curl -k` ishlatilmaydi.

Haqiqiy telefon uchun MacBook/telefon bir Wi-Fi tarmog‘ida bo‘lishi, MacBookga mos DNS nomli ishonchli HTTPS sertifikati va faqat kerakli lokal interfeysga bind kerak. `0.0.0.0` yoki firewall portlari bu ishda avtomatik yoqilmadi. Telefon uchun ishonchli sertifikat/DNS tayyor bo‘lmaguncha token yubormang.

Dart konfiguratsiyasi:
- `--dart-define=USTOZ_API_URL=https://ishonchli-server-manzili:8443`
- `--dart-define=GOOGLE_WEB_CLIENT_ID=haqiqiy-Web-client-ID`
- iOS: `--dart-define=GOOGLE_IOS_CLIENT_ID=haqiqiy-iOS-client-ID`

Bu misoldagi tavsif qiymatlarini haqiqiy konfiguratsiya sifatida ishlatmang. Flutter hech qanday ID yoki server manzili bilan hozircha yig‘ilmadi.

## 4. Real kirish sinovi

Ilova → Profil → Google bilan kirish → Google akkaunt tanlash → ochiq nik → lokal nusxani bog‘lash yoki server nusxasini tiklashni tanlash. CV/testlarni yuborishga alohida tasdiq bor. Serverda boshqa nusxa bo‘lsa ikkinchi aniq tasdiqsiz almashtirilmaydi. Boshqa akkauntga o‘tish oldidan chiqiladi; mehmon va har bir akkaunt papkasi alohida.

## 5. Apple

[Apple 4.8](https://developer.apple.com/app-store/review/guidelines/#login-services) bo‘yicha Google asosiy login bo‘lsa, tegishli istisno yo‘q holatda teng maxfiylikli muqobil login talab qilinadi. Sign in with Apple mos variant bo‘lishi mumkin. Egasi tasdiqlamagani uchun qo‘shilmadi. 5.1.1(v) akkaunt o‘chirish talabi uchun server akkauntini o‘chirish amali tayyorlandi. To‘liq Xcode va iOS qurilma sinovi hali yo‘q.

Rasmiy manbalar:
- https://pub.dev/packages/google_sign_in
- https://pub.dev/packages/google_sign_in_android
- https://pub.dev/packages/google_sign_in_ios
- https://developers.google.com/identity/sign-in/web/backend-auth
- https://pub.dev/packages/flutter_secure_storage
