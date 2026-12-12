# Account Core 1A sessiya holatlari

Joriy checkpointda initializing, signed out, pending tekshiruv, data binding va to‘liq account rejimi mavjud oqim orqali ajratilgan. Pending token controller sessiya maydonlariga yozilmaydi. Native sessiya account, identity va repository tekshiruvlari tugagach xavfsiz xotiraga yoziladi. Unbound sessiyada mavjud lokal/server tanlov ekrani ochiladi. 401 va 403 hisob kontekstini UI’dan olib tashlaydi. Web logout tokenni RAM’dan chiqaradi, so‘ng server revocation javobini kutadi.

Har bir login operatsiyasi egasi tekshiriladi. Bekor qilingan yoki sahifasi yopilgan operatsiyaning sessiyasi e’lon qilinmaydi. Eski server javobi token qaytarsa, ushbu tokenni bekor qilishga urinish bajariladi. Native credential yozuvi tugamaguncha boshqa native login boshlanmaydi.

Qolgan ishlar: spetsifikatsiyadagi S0–S12 holatlarining to‘liq transition testi, alohida offlineUnverified, native qurilmadagi A/B race, process kill/restart va secure storage failure injection.
