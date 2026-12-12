# Account Core 1A tiklash

Private zaxira: `/private/tmp/ustoz-account-core-backup.jkZ6SA`. Katalog va fayllar `umask 077` ostida yaratildi. `SHA256SUMS` history bundle, staged va unstaged patchlar, o‘chirilgan fayllar ro‘yxati, untracked manifest va tar uchun tekshirildi. Bundle alohida katalogga klonlandi. Git status va binary diff mosligi hamda 76 untracked faylning baytlari tasdiqlandi. Zaxiraga ignored konfiguratsiya, DB credential va signing materiallari qo‘shilmadi. Vaqtinchalik katalogni tizim tozalashi mumkin.

Tiklash alohida katalogda bajariladi. Bundle’dan boshlang‘ich branchni klonlang, bo‘sh bo‘lmagan staged patchni `git apply --index`, unstaged patchni `git apply` bilan qo‘llang. Untracked tar’ni chiqaring, saqlangan Git status va diff bilan solishtiring. Asl katalogni almashtirishdan oldin tiklangan nusxani tekshiring.

Birinchi manba checkpoint’i: `7c8ac64ed1f979cbd7e588c88f5ba5ccf04670c5`.

Ushbu checkpoint yangi Alembic revision kiritmaydi. Avvalgi imzolangan build’ni tiklash uchun o‘sha application ID, signing materiali va build konfiguratsiyasi ishlatiladi. Ma’lumotlarni qayta o‘rnatish uchun production bazada destruktiv migratsiya bajarilmagan.
