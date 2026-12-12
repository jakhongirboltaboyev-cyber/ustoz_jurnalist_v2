# Account Core 1A joriy hisobot

**Qabul holati: ACCEPTANCE BLOCKED.** Bu hujjat joriy checkpointni qayd etadi.

Git tiklash sinovi bajarildi. Owner-only grant semantikasi, klient sessiyasini tekshirib e’lon qilish, birinchi login tranzaksiyasi, Web’da Telegram tugmasi va logout, hamda lokal readiness bo‘yicha tuzatishlar kiritildi. Amaldagi Flutter–FastAPI–PostgreSQL arxitekturasi va account identifikatori saqlandi. Brauzer deletion fayllari checkpoint doirasiga kiritildi. Pullik modullar yaratilmagan.

Backend, Flutter account servis va ularning testlari o‘zgardi. Qolgan ishlar test matritsasi, sessiya holatlari, qurilma va xavfsizlik hisobotlarida ko‘rsatilgan. To‘liq state machine, real Android, cross-client, PostgreSQL va benchmark dalillari mavjud bo‘lmaguncha keyingi bosqich qabul qilinmaydi.

## Qabul darvozalari

| Darvoza | Dalil | Holat |
|---|---|---|
| GATE-01 | Git bundle va working tree restore, PR yo‘qligi, deletion manbalari Git’da | Qisman tekshirildi. Qurilmadagi funksional regressiya bajarilmagan. |
| GATE-02 | Mavjud Google verifier, rollback testi, bir xil identity uchun barqaror UUID | Emulator Google chooser’da, foydalanuvchi tasdiqlashini kutmoqda; parallel PostgreSQL sinovi code signature ishonchsiz bo‘lgani uchun BLOCKED. |
| GATE-03 | Pending tekshiruv, Chrome’da A/B race va offline logout | To‘liq S0–S12 va haqiqiy qurilmadagi native restore ochiq. |
| GATE-04 | SQLite sync collision va eski revision replay, lokal repository testlari | Ikki klient, muhitlararo repository migratsiyasi va 1.2.x update ochiq. |
| GATE-05 | Owner-only grant va oddiy akkaunt admin tekshiruvlari | Avtomatik sinovlar o‘tdi. |
| GATE-06 | SQLite migratsiya/readiness va backend lifespan restart | Real PostgreSQL DMG checksum mos, lekin code signature tekshiruvi yaroqsiz; binar ishga tushirilmadi. 5 PostgreSQL testi va Docker image BLOCKED. |
| GATE-07 | Jismoniy qurilma yo‘q; Android Studio AVD ishlatildi | Jismoniy qurilma sinovi BLOCKED; emulator funksional regressiya yo‘llari PASS. |
| GATE-08 | Ikki mustaqil real klient sinovi yo‘q | NOT RUN |
| GATE-09 | 412 Flutter, 6 Chrome, Abituriyent, umumiy offline journey va to‘liq Suflyor audio emulator sinovi | Debug AVD regressiya yo‘llari PASS. |
| GATE-10 | Mahalliy checkpoint va sintetik security regressiyalar | Yakuniy dependency va real release verifikatsiyasi ochiq. |

Kod bosqichi `9df4538ad84bc134edc93a19a1853b1e5cb67659` checkpoint’da. Oldindan mavjud PR olib tashlanishi, deletion sahifasi va build uchun kerakli morfologiya manbalari checkpointga kiritilgan. Oldindan mavjud rollout hujjatlari, skrinshot va IDE sozlamalari ishchi katalogda saqlangan. GitHub push, Render deploy yoki production Neon migratsiyasi bajarilmagan.

## Toza checkout dalillari

`9df4538` ustida dependency resolution, Flutter analyze, 412 Flutter va 6 Chrome testi o‘tdi. Keyingi lokal SQLite backend qayta sinovi 203 PASS va 5 PostgreSQL SKIP berdi. Web release build, legacy worker tayyorlash va uchta deletion/privacy assetining manbaga bayt bo‘yicha mosligi tekshirildi. Android debug APK yig‘ildi. Android 16 emulatorida Abituriyent, offline guest-to-Suflyor journey, Suflyor scrolling, mikrofon yozuvi, ijro, Downloads eksporti va share sheet PASS; jismoniy qurilma mavjud emas. PostgreSQL test serveri ishga tushirilmadi: checksum mos DMG tarkibidagi app va postgres binary code-signature tekshiruvi `invalid signature` bilan tugadi. Docker image tekshirilmadi.

Birinchi checkpoint’dagi xatolarni qayta tiklangan boshlang‘ich nusxada fixture bilan ko‘rsatish mumkin bo‘ldi. U yerda muvaffaqiyatsiz sessiya yozuvidan so‘ng yarimta akkaunt qolgan, admin delegatsiyasi esa amaldagi rol o‘zgarmagan holda muvaffaqiyat qaytargan. Yangilangan kodda bu ikki holat tegishli backend testlaridan o‘tdi.
