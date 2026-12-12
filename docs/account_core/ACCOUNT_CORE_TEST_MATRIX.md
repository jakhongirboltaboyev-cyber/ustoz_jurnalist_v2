# Account Core 1A sinov matritsasi

| ID | Muhit va boshlang‘ich shart | Amal va kutilgan natija | Dalil | Holat |
|---|---|---|---|---|
| BASE-DB | Lokal test SQLite bazalari | Backend baseline to‘plami | 199 o‘tdi, PostgreSQL uchun 4 test skip | PASS |
| BASE-FL | Lokal SDK | Baseline statik tahlil | No issues found | PASS |
| AUTH-TX | Bo‘sh SQLite test bazasi | Sessiya insert xatosidan keyin hech bir yangi account yozuvi qolmaydi | test_failed_first_session_leaves_no_partial_account | PASS |
| OWNER-GRANT | Owner va oddiy fixture akkaunti | Owner-only siyosatida boshqa akkauntga grant 403 | test_owner_binding_rejects_other_privileged_role | PASS |
| SESSION-REVOKE | Yaroqli fixture sessiya | Logout ikki marta 204, keyingi profil so‘rovi 401 | test_login_stable_subject_and_logout | PASS |
| SYNC-OLD | Fixture account, revision 2 | Avvalgi mutatsiya revisionni o‘zgartirmaydi | test_delayed_mutation_cannot_replace_newer_revision | NOT RUN |
| PG-E2E | Alohida PostgreSQL | Migration, parallel login, restart, race va rollback | Izolyatsiyalangan server aniqlanmadi | BLOCKED |
| DEVICE | Jismoniy Android | Google, restore, logout, update va regressiyalar | ADB ro‘yxati bo‘sh | BLOCKED |
| CROSS | Ikki mustaqil klient | Bir xil UUID va sync | Real klientlar bilan bajarilmagan | NOT RUN |
| BENCH | Izolyatsiyalangan warm server | Kamida 30 o‘lchov va p95 | O‘lchov olinmagan | NOT RUN |
