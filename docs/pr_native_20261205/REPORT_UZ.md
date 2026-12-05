# Native PR markazi — lokal integratsiya, 2026-12-06

Holat: lokal integratsiya kodi tayyorlangan; barcha qabul shartlari hali tasdiqlanmagan. Production release emas.

## Arxitektura va fayllar
Flutter native widgetlari: `lib/features/pr_center/page.dart`, `api.dart`. HTML/WebView ishlatilmagan. Mavjud PR Ustasi ichida yangi kirish tugmasi; eski vositalar saqlangan. Monitoring yuqorida: Telegram, Instagram, Facebook qator, platforma va yangi izoh uchun mustaqil bosish zonalari. Besh modul: nashr, izohlar, press-reliz, ish hisoboti, kontent-reja.
Backend `backend/app.py` ga ixtiyoriy pr_center_root factory parametri; standart factory integratsiyani yoqmaydi. PR repodagi `pr_center/native_api.py` mavjud xizmatlarni chaqiradi. Auth: mavjud Ustoz account auth dependency, ikkinchi real ro‘yxatdan o‘tish yo‘q. Personal synthetic workspace mavjud user ID hashiga bog‘langan. Jamoaviy tashkilot siyosati production uchun yakunlanmagan.
Tokenlar boshqa origin'ga uzatilmaydi; oddiy HTTP faqat debug+explicit demo+loopback. Upload chunk SHA256, offset, hajm, ownership tekshiruvlari mavjud. Production DB yoki schema o‘zgarmagan.

## Ishlaydigan lokal yo‘llar
Nashr preview va inson tasdig‘i, uch sun’iy adapter, material/job holatlari; izoh tasniflash, shaxsiy namuna va tavsiya, alohida tasdiqlanadigan sun’iy o‘chirish; hujjat manbali press-reliz, tahrir/tasdiq/eksport; qo‘lda ishlar va to‘rt davr hisoboti; kontent-reja prompt/import/tasdiq/Bajardim/Bajarmadim/oylik natija. Barcha biznes amallari oldingi PR xizmatlaridan qayta foydalanadi.

## Sinovlar
- Oldingi tekshiruv: Flutter 411; qo‘shimcha 5 widget testi bilan 416 passed. 320px, katta matn, dark theme, offline xabar va ikki bosish zonasi tekshirilgan.
- Backend: 210 passed, 4 skipped (201 oldingi + 9 native integration). Sun’iy akkaunt bilan to‘liq ish kuni: 1 material, 3 platforma nashri, 1 press-reliz, 1 bajarilgan vazifa = 5 event; Bajarmadim hisobotga kirmagan.
- Flutter analyze: 5 oldingi warning qolgan; yangi demo fayldagi 2 info tuzatilgan. Yakuniy saqlangan log evidence/analyze.txt.
- Flutter Web debug build muvaffaqiyatli (lib/pr_center_demo.dart); avvalgi vaqtinchalik build/loglar keyingi muhitda saqlanmagan. Release Web build yakuniy dalili yo‘q.
- Android integration test APK assembleDebug va o‘rnatishdan o‘tgan, keyingi bosqich 39 daqiqada yakunlanmagan; faqat bizning test jarayoni to‘xtatilgan. Android E2E PASS emas. integration_test/pr_center_native_device_test.dart qayta bajarish uchun mavjud; OS picker fixture bilan almashtirilganini unutmaslik kerak.
- iOS: joriy tekshiruvda Xcode/Simulator mavjud emas; build yoki qurilma testi bajarilmadi.
- PR oldingi baseline 632 passed qayd etilgan. Oxirgi qayta bajarish: 615 test, 3 error va setUpClass sabab qolganlari bajarilmagan. native_media_probe_unavailable / native_document_tools_unavailable. Xom log evidence/pr_regression_latest.txt; barcha PR regressiyalari yakuniy muhitda o‘tdi deb bo‘lmaydi.
- Native Flutter Web sahifa ochilib, accessibility orqali Ustaxona navigatsiyasi kuzatilgan. Yakuniy monitoring/beshta modul skrinshotlari saqlanmagan; skrinshot talabi bajarilmagan.

## Qolgan chegaralar
Haqiqiy platformalar ulanmagan; real nashr, izoh o‘chirish yoki model chaqiruvi bo‘lmagan. API o‘chiq bo‘lsa interfeys xato ko‘rsatadi; to‘liq offline PR biznes rejimi yaratilmagan. Ochiq sahifadagi timer eslatmasi OS push eslatmasi emas. Account deletion bilan personal PR fayllarini tozalash/retention siyosati production oldidan kelishilishi kerak. PDF/media native vositalari deployment muhitida alohida tekshirilishi kerak. Real account login qurilma testi bajarilmagan.

## Lokal ishga tushirish
Mavjud backend Python muhitida:
```
backend/.venv/bin/python -B -m backend.pr_center_local --pr-source /TO/PR_AI --state /PRIVATE/NEW_SYNTHETIC_STATE --port 18906
flutter run --target lib/pr_center_demo.dart --dart-define=USTOZ_PR_DEMO=true --dart-define=USTOZ_PR_SERVER=http://10.0.2.2:18906
```
Android emulyatoriga 10.0.2.2, Mac/Web uchun 127.0.0.1. Demo alohida debug entry; real release lib/main.dart o‘zgarmagan. PR manzili parametr, production sirlar talab qilinmaydi. Lokal synthetic Google verifier haqiqiy autentifikatsiya sifatida taqdim etilmaydi.

## Zaxira va rollback
Ikkala repo branch: feat/ustoz-pr-native-20261205. App baseline eba7a839; PR baseline 6a9132c1. Sibling *_integration_backups_20261205 kataloglarida Git bundle va working-source ZIP mavjud; cache/venv/model weights nusxalanmagan, lokal maxfiy fayllar private ZIP ichida, Gitga kiritilmaydi. ZIP CRC tekshiruvlari o‘tgan. Barcha avvalgi dirty fayllar saqlangan; testlar qayta yaratgan CV PDF dalillari zaxiradagi asl baytlariga qaytarilgan.
Rollback uchun yangi alohida checkout/worktree'da baseline Git bundle va working-source ZIP'dan tiklash; joriy dirty ishlarni reset --hard bilan yo‘qotmang. Integratsiya commitlarini keyinchalik revert qilish mumkin, undan oldin yangi zaxira oling.

Push/deploy, Neon/Render, eski bot/tunnel o‘zgartirilmagan. To‘liq qabul uchun native media/PDF vositalarini tiklash, PR regressiyalarini va Android E2E'ni qayta bajarish, iOS/Web release build va barcha skrinshotlarni olish qolgan.
