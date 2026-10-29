# «Yana bir qadam.» — haqiqiy lokal yadro

Sana: 2026-10-29. Loyiha: `/Users/macbookpro/Documents/ustoz_jurnalist_v2`.
Asosiy talab: tayyor modullarni qayta yozmasdan, foydalanuvchining amalda bajargan
ishiga asoslanadigan ixtiyoriy keyingi qadam. ML/AI modeli qo‘shilmadi.

## Boshlang‘ich holat va zaxira

Ish boshlanganda Suflyor/Notiqlik ishlari commit qilinmagan edi. Ular yo‘qotilmadi:
maxfiylik skanidan keyin lokal `a731246` baseline commitida saqlandi.
Git identity sozlanmagani sabab commit faqat shu buyruq uchun `Codex <codex@localhost>`
atributsiyasi bilan yaratildi; global Git konfiguratsiyasi o‘zgarmadi.

Source zaxirasi: `/Users/macbookpro/Documents/ustoz_jurnalist_backups/journey_20261029_141621/`.
`source-before-core.tar.gz`, `history.bundle` va checksums.json bor. Bundle verify,
arxivning o‘qilishi/fayl soni tekshirildi. Source zaxira ignored .env yoki telefon
xotirasining nusxasi emas. Oldingi emulyator ma’lumotlari verified backup’i ham
`notiqlik_20261029_115329/emulator-data-verified.tar`da mavjud.

Branch: `feat/ecosystem-core-20261029_141621`. GitHub push yoki Render deploy yo‘q.
Backend, PostgreSQL/Neon, bot tokenlari, .env/telegram.env va OAuth sozlamalari
ushbu vazifada o‘zgartirilmadi. Yangi paket qo‘shilmadi.

## Oldingi yadro nega foydalanuvchiga ishlamayotgandek ko‘ringan

Baseline `a731246` tekshirildi. Eski yadro butunlay yo‘q emas edi: quiz, eski dars
va Fake News yakunlari uchun adapterlar, CoreMemory va tavsiya UI’si bor edi.
Muammolar aniq integratsiya/izolyatsiya kamchiliklari edi:

1. `DemoState.restore` bitta CV/identity xatosida core’ni ham bo‘shatib, global
   state’ni readOnly qilar edi. Tavsiya saqlash CV/account snapshot’iga bog‘liq edi.
2. `coreCatalog` yangi Notiqlikning besh real darsini, Suflyor sessiyalarini va
   audio saqlashni bilmas edi. Notiqlik o‘z alohida repository’sida ishlardi.
3. Home’da Tahlilchi/O‘girish uchun faqat sahifani ochish yozilardi. Tekshiruv yoki
   transliteratsiya muvaffaqiyatli tugashi yadroga yetib bormas edi.
4. `RecommendationEngine.rank` 20 daqiqalik birinchi jurnalistika darsini default
   10 daqiqa filtri bilan chiqarib yuborar edi; boshlangan ish ham davom ettirish
   sifatida taklif qilinmasligi mumkin edi.
5. Weighted scoring qat’iy «foydalanuvchi tanlovi → davom ettirish → real natija»
   tartibini kafolatlamas edi. Eski `decide` accepted/completed javobidan keyin
   bir kunda qayta-qayta yangi decision yaratishi mumkin edi.
6. CV tugallanmagan bo‘lsa o‘sha sahifa tavsiyaga kira olardi. Nosoz bo‘lim uchun
   capability gate yo‘q edi. Pullik demo katalogining haqiqiy narx/availability
   manbasi ham yo‘q edi.
7. Account initializer ilova UI ochilishidan oldin await qilinardi. Endi guest UI
   birinchi ochiladi, mavjud account tiklanishi fonida yakunlanadi. Auth algoritmi
   yoki server credentiallari qayta yozilmadi.

Account/CV foydalanuvchi bahosiga ko‘ra muammoli. Ushbu vazifa ularni qayta
ishlab chiqish yoki production-ready deb e’lon qilish emas. Mavjud CV model/PDF va
account testlari o‘tdi, ammo bu haqiqiy login va CV foydalanuvchi oqimining barcha
muammolari tuzaldi degani emas. Yadro ularning ishlashiga qaram bo‘lmaydi.

## Qayta ishlatilgan kod va yangi izolyatsiya

`ActivityEvent`, `CoreMemory`, `CoreAnalysis`, metadata modellari, FileRepository,
mini-darslar, quiz, Fake News, Notiqlik va Suflyor saqlandi. ActivityEvent’ga
backward-compatible `actor`, `action` va faqat sonli `counters` qo‘shildi.

Operatsion qatlam `lib/core/journey/`da: repository adapterlari, JourneyController,
DailyActionPlanner, JourneyScope/Host, JourneyCoordinator va mavjud karta UI’siga
adapter. Bu demo ma’lumot generatori emas: doimiy repository va real widget/domain
callbacklaridan oziqlanadi. Eski engine/model/testlar eski snapshotlarni o‘qish va
moslik uchun qoldirildi. `journeyManaged` faol bo‘lsa eski collector parallel
hodisa yig‘maydi va eski engine yangi tavsiya yozmaydi.

```mermaid
flowchart LR
  A[Tayyor modullarning muvaffaqiyatli amali] --> B[Minimal typed adapter]
  B --> C[Actor bo‘yicha lokal ActivityRepository]
  C --> D[CoreMemory va tekshirilgan quiz tahlili]
  D --> E[Deterministik DailyActionPlanner]
  E --> F[Mavjud Bugungi qadam kartasi]
  F --> G[JourneyCoordinator]
  G --> H[Mavjud dars yoki vosita]
  F --> I[Qabul qilish / o‘tkazish / yashirish]
  I --> C
```

Native storage: application-support/journey/<SHA256 owner>/history.json.
Web: shu origin’dagi `ustoz.journey.<scope>` localStorage. Guest kaliti barqaror,
account kaliti backend origin + mavjud UID’dan hash olinadi. Email/token yo‘q.
Bu repository Account outbox’iga qo‘shilmaydi va serverga yuborilmaydi.

Root UI yadro yuklanishida bloklanmaydi. Scope oldindan barqaror o‘rnatiladi;
controller tayyor bo‘lganda Navigator yoki ochiq sahifa qayta yaratilmaydi.
Yuklanish paytida eskirgan CV tavsiyasi chiqarilmaydi. Repository xatosi aniq
ko‘rsatiladi; xato bo‘lsa «doimiy saqlandi» deb ko‘rsatiladigan silent in-memory
fallback ishlatilmaydi. Qolgan vositalar ochiq qoladi.

## Hodisalar va haqiqiy bog‘lanishlar

| Manba | Qachon yoziladi | Yadro oladigan ma’lumot | Bog‘lanish |
|---|---|---|---|
| Dars | Sahifa ochilishi/yakunlash amali | lesson_started / lesson_completed, ID, vaqt | Davom ettirish; keyingi dars |
| Quiz | Haqiqiy javoblar baholangach | quiz_completed, topic correct/incorrect | Mos bepul mini-dars, keyin qayta mashq |
| Notiqlik | Real cycle yoki foydalanuvchi Bajardim bosishi | breathing_exercise_completed / pronunciation_exercise_completed / practice_completed | Shu darsni saqlangan mashqdan davom ettirish |
| Notiqlik yakuni | Kerakli mashqlar saqlanib dars tugatilgach | lesson_completed | Keyingi Notiqlik darsi |
| Tahlilchi | Stale bo‘lmagan natija hisoblangach | text_analyzed; findings, mixedScripts, apostropheSuggestions soni | Aralash yozuv → O‘girish; tutuq farqi bo‘lgan taklif → mos bepul qoida |
| O‘girish | Convert muvaffaqiyatli tugagach | text_transliterated; direction, reviewCount | Faoliyat tarixi/qiziqish konteksti; semantik xato uydirilmaydi |
| Oddiy Suflyor | Haqiqiy scrolling bo‘lib, oynadan chiqilganda | teleprompter_session_completed; faol sekundlar | Ixtiyoriy Notiqlik |
| Audio | Haqiqiy lokal fayl/metadata commitidan keyin | audio_recording_saved; davomiylik, qayta tiklanmaydigan hashed identity | Amaliyot dalili; CV ball yo‘q |
| Birinchi/yakuniy audio | Mavjud rozilikli profilga biriktirilgach | baseline_audio_saved / final_audio_saved | Mavjud Notiqlik oqimi; 30 kun/5 dars qoidasi o‘zgarmaydi |
| Fake News | Mavjud engine tekshirgan raund saqlangach | game_completed, scenario ID, vaqt | Manbani tekshirish darsi ixtiyoriy |
| Tavsiya | Haqiqiy ochish/rad etish/yashirish | RecommendationFeedback accepted/dismissed, decision ID, kun | Cooldown, hide, tarix |

Sahifani ochish hech qachon «bajarildi» emas. Bitta talaffuz mashqi butun darsni
bajardi deb yozilmaydi. Baseline audio ham darsni yakunlamaydi. Suflyor shunchaki
ko‘rsatilsa completion yo‘q; real harakat va foydalanish bo‘lishi kerak.

Imlo lug‘atda topilmagan so‘z «aniq xato» deb talqin qilinmaydi. Taklifdagi tutuq
farqi va mixed-script kabi modul haqiqatda beradigan belgilar ishlatiladi. Mos
kategoriya bo‘lmasa tegishli bo‘lmagan dars o‘ylab topilmaydi. Tahlilchi hech qanday
matn mazmuni/faktcheking bahosini bermaydi.

Fake News’dagi rolga bog‘liq tanlov mahorat yoki quiz xatosi deb talqin qilinmaydi.
Diagnostik need hisobida faqat quiz_completed’ning tekshirilgan javoblari qatnashadi.
O‘yin uchun kuzatilgan yakun va ixtiyoriy bepul dars bog‘lanishi bor; professional
skill ball yoki tasdiqlangan CV reytingi yo‘q.

## Tavsiya qoidalari

1. Foydalanuvchi o‘zi tanlagan davom ettirish — eng yuqori prioritet.
2. Boshlangan/tiklangan amaliy ish — keyingi prioritet; eng so‘nggi unfinished ish
   oldinroq. Boshlangan uzun dars vaqt limitiga qaramay davom ettirilishi mumkin.
3. Haqiqiy natijaga mos mashq: quiz topic flags, aniq mixed-script/tutuq taklifi,
   Notiqlik/Suflyor amaliyoti, kuzatilgan o‘yin yakuni.
4. Qisqa bepul dars yoki kunlik test.
5. Foydalanuvchi o‘zi belgilagan qiziqishga mos vosita.
6. Faqat tasdiqlangan real catalog quote + availability, bepul prerequisite va
   explicit qiziqish bo‘lsa, alohida opt-in bilan chuqur pullik kurs.

Har candidate’da reason, mavjud event ID’lari va ichki priority bor. Bular CV
reytingi emas. Deterministik tie-break content ID; continuation uchun vaqt ham
hisobga olinadi. Yangilik yoki skill haqidagi soxta xulosa yo‘q.

Bir vaqtning o‘zida bitta asosiy karta. Qabul qilingan ish ixtiyoriy davom etadi.
Bajarilgach o‘sha kunning asosiy natijasi saqlanadi; keyingi darsni taklif qilish
«ixtiyoriy keyingi qadam» orqali, faqat foydalanuvchi bosganda ochiladi. Har bir
hodisada o‘nlab yangi vazifa chiqarilmaydi. O‘tkazish cooldown’i 2 kun; yashirish
saqlanadi, tarixni tozalash uni ham bekor qiladi. Boshqa qadamni tanlash va barcha
modul linklarini alohida yoqib-o‘chirish mumkin. Foydalanuvchi 5/10/20 daqiqalik
imkoniyati va qiziqishlarini o‘zi tanlaydi.

Actual course inventory/price provider hozir yo‘q: default VerifiedCourseOffer
ro‘yxati bo‘sh, shuning uchun real foydalanuvchiga pullik taklif chiqmaydi.
Adapter va qoidasi testlangan, lekin bu «pullik kurslar ulanib bo‘ldi» degani emas.
To‘lov yoki «sotib olindi» holati qo‘shilmadi.

## Saqlash, migratsiya va maxfiylik

Outer schemaVersion=1 mavjud repository bilan mos; ichki journeyVersion=2.
Eski CoreMemory’dan faqat tanilgan ID/topic/outcome olinadi. Eski game article,
CV, token va matn mazmuni ko‘chirilmaydi; ID’lar hash qilinadi. Feedback/rejection
saqlanadi. CV parser xatosida original snapshot’dan faqat core qismi alohida
read-only adapter orqali tiklanishi mumkin; CV fayli tuzatilmaydi yoki almashtirilmaydi.

Notiqlik alohida adapterdan faqat completed lesson ID, exercise ID va cycle
sonlarini beradi. Oldingi vaqti mavjud bo‘lmagan mashq bugun bajarildi deb
uydirilmaydi: module_progress_restored sifatida ajratiladi. Dars completion
summary’si saqlanadi. Clear marker eski tarixni avtomatik qayta import qilishdan
saqlaydi. Future schema/actor nomosligi readOnly bo‘ladi; asl fayl ustiga yozilmaydi.

Atomik yozish va backup mavjud FileRepository’dan. Write xatosida muvaffaqiyat
ko‘rsatilmaydi, oldingi xotira qaytariladi. Idempotent action IDs ikki marta
sanashdan saqlaydi. Per-module queue va yaxlit snapshot yozish navbati bor.

90 kunlik hodisa/tavsiya izi; tugallangan darslarning minimal summary’si qoladi.
«Tarixni tozalash» ushbu repositoryning previous/recovery nusxalarini ham tozalaydi,
ammo dars/Notiqlik/audio natijalari o‘chmaydi. Eski global snapshot va qo‘lda olingan
loyiha zaxiralari moslik/qayta tiklash uchun saqlangan arxivlardir; yadro ularga
endi yangi hodisa yozmaydi. Ulardan o‘chirilgan tarix qayta import qilinmaydi.

Login paytida avtomatik merge yo‘q. exportForTransfer/importApproved faqat aniq
confirmed bilan additive ko‘chirish interfeysi; UI/server transferi ulanmagan.
ProfessionalEvidenceGateway kelajakdagi CV/Portfolio uchun typed interface;
haqiqiy verified sink hozir ulanmagan. Hech qanday CV ball yozilmaydi.

## Sinovlar

- Yakuniy Flutter analyze: xatosiz (final log tekshirildi).
- To‘liq test suite: **261/261 o‘tdi**. Fake News rolga bog‘liq harakatlarini
  quiz bilim xatosi sifatida baholamaslik regressiyasi ham o‘tdi.
- Core uchun 38 yangi test: fresh guest, durable restart, completed daily freeze,
  manual selection, actual quiz weakness, Notiqlik partial/full completion,
  ready/disabled modules, word/privacy allowlist, source/actor isolation, migration,
  CV corrupt snapshot recovery, opt-out/single collector, fake paid-source gates,
  unsupported future schema, failed disk, safe navigation and loading fallback.
- Real widget tugmalari orqali Tahlilchi/O‘girish va actual scrolling Suflyor
  adapterlari tekshirildi. Birinchi audio fixture’si modulning haqiqiy lokal file
  commitini ishlatadi, ammo u human-recorded audio emas. Oldingi Notiqlik ishida
  real Android OGG codec/playback/save/share sinovlari bajarilgan.
- Backend testlari: 126/126; bitta mavjud Starlette/httpx deprecation warning.
- Web build faqat izolyatsiyadagi temp katalogda, live Telegram build o‘zgarmadi.

### Android — real native oqim

API 36 emulator, `--no-uninstall`. Faqat emulator Wi-Fi/mobile data o‘chirildi;
MacBook serveri tarmog‘iga tegilmadi. Alohida `native-offline` activity repository
va `journey-native-test-user` fixture ishlatildi, real akkaunt/CV ma’lumotlari emas.
Natijalar test avtomatizatsiyasining real widget/engine/I/O amallari; ularni
haqiqiy insonning kasbiy mahorati yoki shaxsiy natijasi sifatida ko‘rsatmaymiz.

Quyidagilar o‘tdi:

- AccountScope’siz/readOnly CV fixture bilan guest kunlik karta.
- Mavjud quiz’ni haqiqatan yechish → tekshirilgan javob flaglari → mos bepul dars.
- Darsni yakunlash → kunlik asosiy natijani saqlash → ixtiyoriy keyingi qadam.
- Notiqlik mashqini qisman bajarish → diskka yozish → controller/UI qayta ochish
  → keyingi bajarilmagan mashqdan davom ettirish.
- Haqiqiy imlo tekshiruvi → mixed-script belgisi → O‘girish tavsiyasi.
- Haqiqiy transliteratsiya tugmasi → hodisa; ikki test matni core JSON’da yo‘qligi.
- Tarix ko‘rinishi va tozalash; bajarilgan dars summary’si saqlanishi.

Native test **1/1 All tests passed** bilan tugadi. Dastlabki emulator rendering
stall’i sovuq qayta yuklash bilan hal qilindi (wipe-data yo‘q). Bir test kutilmasi
bajarilgan kunlik vazifa o‘rniga darhol yangi vazifa chiqishini kutgan; bu talabga
zid bo‘lgani uchun test va ixtiyoriy keyingi qadam havolasi aniqlashtirildi.
Bu xato urinishlar muvaffaqiyatli sinov sifatida sanalmadi.

`docs/screenshots/journey/`da 8 haqiqiy native PNG:
01-daily-guest, 02-quiz-to-lesson, 03-daily-completed, 04-restarted,
05-notiqlik-resume, 06-analysis-to-script, 07-private-tools, 08-event-history.
Rasmlar olingan buildda tarix nomlari texnik edi; final UI ularni o‘zbekcha
ko‘rsatadi. Hodisa JSON turlari o‘zgarmadi. Main account bootstrap ham endi UI’ni
kutkazmaydi; native fixture test asosiy login main’ini ishga tushirmaydi.

## Chegaralar va keyingi haqiqiy integratsiyalar

- Real Account server login/sync va Guest→Account transfer UI bu vazifada
  tuzatilmadi. Explicit local transfer API bor, avtomatik merge yo‘q.
- Real CV/Portfolio evidence sink va certified professional rating ulanmagan.
- Real pullik course inventory/price/entitlement/to‘lov provider yo‘q; defaultda
  paid tavsiya o‘chiq. Testdagi TEST PRICE fixture real narx emas.
- iOS real build/device testi yo‘q: to‘liq Xcode mavjud emas.
- Flutter Web release kompilyatsiyasi sinovdan o‘tgan; yangi core Telegram yoki
  Render’ga avtomatik deploy qilinmadi. Live bot/backend konfiguratsiyasi saqlandi.
- Native qayta ochish controller/Navigator’ni yangi instance bilan real diskdan
  restore qilishni tekshiradi. OS process-kill recovery va fizik telefon sinovi
  alohida qoladi. Account sign-in vaqtida actor almashishi mavjud UI siyosati
  bilan ishlaydi; shaxsiy matnlar uchun yangi yashirin autosave qo‘shilmadi.

O‘zgargan fayllar: `changed-files.txt`. Natijalar: `result.json`. Final commit
identifikatori Git tarixida va foydalanuvchiga berilgan yakuniy hisobotda ko‘rsatiladi.

Yakuniy manbadan Android debug APK va izolyatsiyadagi Flutter Web release build
muvaffaqiyatli yig‘ildi. 8 native skrinshot vizual ko‘rib chiqildi (jumladan
quiz tavsiyasi, Notiqlik resume, mixed-script tavsiyasi va tarix sozlamalari).
Maxfiylik skani o‘zgargan/yangi matn fayllarida token/private-key/credential URL
topmadi. Backend fayllari o‘zgarmadi; `.env` va `telegram.env` Git tomonidan ignored.

Sinovdan so‘ng oddiy `lib/main.dart` APK emulyatorga `install -r` bilan
o‘rnatilib ochildi; uninstall/data-clear qilinmadi. Emulyatorning avvalgi
Wi-Fi/mobile data yoqilgan holati tiklandi.
