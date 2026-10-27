# Neon migratsiyasidan oldingi tekshiruv — 2026-10-27

Holat: lokal zaxira tekshirildi. Neon Direct tekshiruvining haqiqiy hisoboti hali kelmadi; target versiyasi va mosligi hozir tasdiqlanmagan. Neon’ga restore, migration yoki boshqa yozish buyrug‘i bajarilmadi.

## Lokal natijalar

- Snapshot vaqti: 2026-10-27T17:28:25.907298+05:00
- PostgreSQL: **18.6 (Postgres.app)**
- pg_dump: **pg_dump (PostgreSQL) 18.6 (Postgres.app)**
- Kodlash: **UTF8**
- Public jadvallar: **8**
- Jami yozuv: **0**
- Hisoblar va pg_dump bitta exported REPEATABLE READ / READ ONLY snapshot’dan olingan. Ishlayotgan ilovaga write freeze yoki stop yuborilmagan.

| Jadval | Yozuvlar |
|---|---:|
| `auth_identities` | 0 |
| `cv_data` | 0 |
| `learning_progress` | 0 |
| `profiles` | 0 |
| `sync_records` | 0 |
| `test_results` | 0 |
| `user_sessions` | 0 |
| `users` | 0 |

Server bazasining hozir bo‘shligi ilovadagi barcha ma’lumot yo‘q degani emas: mehmon CV, test/o‘yin natijalari telefon yoki brauzer xotirasida bo‘lishi mumkin. Ular ushbu PostgreSQL dumpga kirmaydi.

## Zaxira

`/Users/macbookpro/Documents/ustoz_jurnalist_backups/postgres_pre_neon_20261027_172825/database.dump`

- Hajm: 11737 bayt.
- SHA-256: `869422793f0dd4ed38c7e48474aab71cc418468408d5d6f7f30d03ba114b09b9`
- Papka 0700, dump va private metadata 0600 huquqi bilan yaratilgan.
- pg_restore arxiv ro‘yxati tekshirildi, sakkizta TABLE DATA qismi sanaldi.
- Arxivning barcha data qismlari pg_restore bilan /dev/null’ga to‘liq dekodlandi. Hech qaysi bazaga restore qilinmadi.
- Bu o‘qiladigan arxiv ekanini tasdiqlaydi; haqiqiy maqsadga restore sinovi hali bajarilmagan.
- Mavjud lokal .env, telegram.env, run.py va polling kodi mazmuni o‘zgarmagan.

## Neon Direct ulanish tartibi

1. Neon Console’da kerakli project/branch/database/role’ni tanlang, Connect oynasida Connection pooling’ni OFF qiling. Host tarkibida `-pooler.` bo‘lmasin. Parol yoki to‘liq connection stringni chatga yubormang.
2. VS Code terminalida repo ildizidan quyidagini bajaring:

```sh
zsh scripts/check_neon_readonly.command
```

3. To‘liq Direct ulanish satri bitta yashirin promptda so‘raladi; uni chatga yubormang. Prompt wrapper qiymatlarni faqat child process environment’iga uzatadi. `.env`, `telegram.env`, shell history yoki kodga yozmaydi.
4. Tekshiruvchi `NEON_DIRECT_HOST`, `NEON_DATABASE`, `NEON_USER`, `NEON_PASSWORD`ni muhitdan oladi. To‘liq password’li URL qabul qilmaydi. Port ixtiyoriy `NEON_PORT`, standart 5432.
5. TLS `verify-full`, `channel_binding=require` va ishonchli CA ishlatiladi. `default_transaction_read_only=on` hamda REPEATABLE READ READ ONLY tranzaksiyasi o‘rnatiladi. Faqat server versiyasi, kodlash va public jadval hisoblari o‘qiladi, oxirida rollback bajariladi. DDL, INSERT, UPDATE, DELETE, pg_restore yoki Alembic yo‘q.
6. Natija `Documents/ustoz_jurnalist_backups/neon_preflight_reports/` ichida 0600 JSON bo‘ladi. Unda host, database nomi, login, parol, token va ulanish URL’i yo‘q. Natija tayyor bo‘lgach faqat “Neon tekshirildi” deb xabar berish yetarli.

Agar muhit o‘zgaruvchilari avvaldan shu VS Code terminalida xavfsiz sozlangan bo‘lsa, prompt wrapper o‘rniga:

```sh
backend/.venv/bin/python -m backend.neon_readonly_preflight
```

VS Code terminalida belgilangan env boshqa terminal/processlarga avtomatik o‘tmaydi; tekshiruvchi o‘sha terminalning o‘zida ishga tushiriladi. Read-only rol barcha kerakli jadvallarni o‘qiy olishi kerak; noto‘liq ruxsatlarda hisoblar taxmin qilinmaydi, tekshiruv xato bilan to‘xtaydi.

## Xavfsizlik bahosi va keyingi qadam

- Lokal tayyorgarlik: zaxira va snapshot hisoblari tasdiqlangan.
- Neon tayyorgarligi: haqiqiy read-only hisobot kelmaguncha noma’lum.
- Target PostgreSQL major versiyasi 18 dan past bo‘lsa, avtomatik restore boshlanmaydi; mos major tanlanishi yoki alohida compatibility sinovi talab qilinadi.
- Target’da mavjud jadvallar/yozuvlar bo‘lsa, ularni almashtirish yoki --clean ishlatish uchun hozir ruxsat yo‘q.
- Target bo‘shligi, versiya, TLS va huquqlar tasdiqlangandan keyingina alohida ruxsat bilan restore rejalashtiriladi. Restore’dan so‘ng sxema/satr/constraint taqqoslash va validated --adopt-existing bosqichi kerak.
- Ilova shu vaqt orasida yangi yozuvlar saqlasa, hozirgi dump joriy holatdan ortda qoladi. Haqiqiy ko‘chirish oldidan kelishilgan qisqa write freeze va yangi yakuniy dump zarur bo‘lishi mumkin.

## Vosita sinovi

Read-only helper’ning 7 ta soxta ulanish testi o‘tdi: Direct host, pooling rad etilishi, muhitdan parol, TLS, faqat o‘qish so‘rovlari va report redaction. Bu haqiqiy Neon bilan ulanish tekshiruvi o‘rnini bosmaydi.

Rasmiy manbalar:
- https://neon.com/docs/connect/connection-pooling
- https://neon.com/docs/import/migrate-from-postgres
