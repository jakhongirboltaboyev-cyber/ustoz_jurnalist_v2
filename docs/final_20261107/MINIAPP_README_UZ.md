# Mini App web paketi

- Variant: `miniapp` (faqat Ustaxona va Kurslar).
- Manba commit: `f521231d51fb674c7891bc4f5c5047f2a3f3985d`.
- `web/` — qayta yig'ilgan statik Flutter Web fayllari; `BUILD_VARIANT.json` — build metama'lumoti.
- Lokal ko'rish: `python3 -m http.server 8000 --directory web`, so'ng `http://localhost:8000` ni oching.
- Telegram'da ishlatish uchun HTTPS hosting va bot/mini-app sozlamalari kerak; bu paket deploy qilinmagan.
- Haqiqiy Telegram login, bot va production server bilan sinov bajarilmagan. Bu paket server sozlamalarini yoki maxfiy tokenlarni o'z ichiga olmaydi.
