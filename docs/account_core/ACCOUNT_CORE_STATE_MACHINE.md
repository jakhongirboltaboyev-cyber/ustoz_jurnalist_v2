# Account Core 1A sessiya holatlari

Joriy checkpointda initializing, signed out, pending tekshiruv, data binding va to‘liq account rejimi mavjud oqim orqali ajratilgan. Pending token controller sessiya maydonlariga yozilmaydi. Native sessiya account, identity va repository tekshiruvlari tugagach xavfsiz xotiraga yoziladi. Unbound sessiyada mavjud lokal/server tanlov ekrani ochiladi. 401 va 403 hisob kontekstini UI’dan olib tashlaydi. Web logout tokenni RAM’dan chiqaradi, so‘ng server revocation javobini kutadi.

Qolgan ishlar: spetsifikatsiyadagi S0–S12 holatlari va to‘liq transition testi, alohida offlineUnverified, foydalanuvchi tashabbusi bilan pending loginni bekor qilish, A va B ketma-ket login generation testi, process kill/restart hamda secure storage yozuvini failure injection bilan tekshirish.
