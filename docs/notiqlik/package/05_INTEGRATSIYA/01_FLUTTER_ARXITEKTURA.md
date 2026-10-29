# Work integratsiya yo‘riqnomasi

## Ishni boshlashdan avval
Mavjud Flutter arxitekturasini, route system, local database, platform-permissions, git status, mavjud `Ustaxona` UI, `Kurslar` va `Profil`ni o‘qib chiq. Bu paketdagi nomlar real dart path emas; loyihada o‘zingcha yangi parallel kurs skeleti yaratma. Ishtirokchi akkaunti/guest progress to‘g‘ri bog‘langanini aniqlash. Mavjud narsani takror kodlama.

## Tavsiya qilingan domenlar
`notiqlik_content` (rasmlar, lesson metadata, 17 exercise JSON); `notiqlik_progress` (local state); `breath_timer` (elapsed based); `syllable_player` (highlight); `phrase_segmenter` (word boundaries); `pronunciation_cards`; `teleprompter` (scroll engine); `audio_recorder` (media API); `notification_scheduler` (OS local notification) va `baseline_final_comparison` (private account storage).

## Chegaralar
- Flutter UI: kurs dars sahifasi, universal Ustaxona Suflyor. Dizayn saqlanadi.
- Lokal ma'lumot: audio fayllar app-private sandbox + oshkor etmaslik; metadata progress bazada.
- Postgres/backend: foydalanuvchi roziligisiz katta audio fayllarni yuborma. Sync xulqi alohida tasdiqlansin.
- Suflyor matn scrolling rasm qo‘shishni talab qilmaydi; custom Flutter widget bilan.
- Screen reader va text scale; large letters, landscape; back handling, permission handling, speed slider persistence.
- 8/5 timed lesson monotonic elapsed; repeated loops & background cases.
- 17 exercise from JSON with full lines; tests verify.
- Session completeness: user pressed «Bajardim» or timer genuinely completed; no fake completion.

## Amalga oshirish tartibi
1) Existing project audit + backup + baseline tests. 2) 6 tasvir asset manifest. 3) 5 dars kontent va route. 4) mashq UI funksiyalari. 5) Suflyor + audio. 6) baseline/final data. 7) notifications + regression QA. Har bosqichdan keyin userga ekran, natija va real test ko‘rsat; yakuniy ish deb ko‘rsatishdan oldin real qurilmada audio va notif ishlashini tekshir.
