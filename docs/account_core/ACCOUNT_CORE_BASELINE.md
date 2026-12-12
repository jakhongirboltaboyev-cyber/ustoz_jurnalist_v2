# Account Core 1A bazaviy holati

2026-12-12 kuni ish `release/play-no-pr-20261210_033633` branchidagi `5a69e3470abe319bf1ebea4b162c6af199d44341`dan boshlandi. Upstream va staged diff mavjud emas edi. Ishchi nusxada 23 tahrir, 6 o‘chirish, 76 untracked fayl bor edi. Avvalgi audit bilan Git holati mos keldi. `git diff --check` toza. Joriy branch `feat/account-core-hardening-20261212`.

Backend bazaviy sinovi 199 PASS, 4 PostgreSQL testi skipped. Flutter bazaviy `flutter analyze --no-pub` xatosiz. Bazaviy Flutter test to‘plami tahrirlardan oldin bajarilmadi.

Lockfile’dagi asosiy versiyalar: google_sign_in 7.2.0, flutter_secure_storage 11.2.0, FastAPI 0.162.0, SQLAlchemy 2.0.55, Alembic 1.20.1, psycopg 3.3.6.

Boshlang‘ich nosozliklar: Web’da Google tugmasi Telegram tugmasini yashirardi, client pending sessiyani erta e’lon qilardi, owner-only siyosatida samarasiz rol grantiga muvaffaqiyat qaytarilardi, brauzer deletion fayllari untracked edi. Lokal runner bazaviy schemani yaratib, keyingi jadvallar mavjudligini tekshirmas edi.

Tiklangan boshlang‘ich checkout’da ikki nosozlik fixture bilan qayta ko‘rsatildi. Sessiya INSERT’i xatoga uchraganda HTTP 500 va bazada bitta yangi account yozuvi qoldi. Owner oddiy akkauntga admin grant qilganda HTTP 200 va `granted` oldi, target’ning haqiqiy rollari `['user']` bo‘lib qoldi.
