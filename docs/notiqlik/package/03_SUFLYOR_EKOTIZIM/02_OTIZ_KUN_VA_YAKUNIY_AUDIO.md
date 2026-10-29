# Notiqlik mashqlari, 30 kunlik sikl va taqqoslash

## Asosiy kelishilgan talab
Birinchi baseline ovoz profilga saqlanadi. Notiqlik bir oy mashq: **kuniga ikki mahal** (ertalab/kechqurun) eslatmalar va bajarilganlik qaydi. **Bir oy va barcha Notiqlik darslari yakunlangachgina** ikkinchi ovoz yozish va oldingi/hozir solishtirish so‘raladi. Muddatdan oldin final comparison ochilmasin.

## Progress modeli
- `baseline_audio_id`, baseline_completed_at, user ID (private), lesson completion by id, thirty_day_start, sessions by date and time slot (AM/PM), notification_settings.
- `days_elapsed >= 30` AND `all_five_lessons_completed` -> final comparison invite eligible. **60/60 mashq sharti kerakmi — foydalanuvchi hali aniqlashtirmagan.** Hozir 60 ni qattiq blokirovka sharti deb qabul qilma; faqat ko‘rsat.
- Ikkinchi ovoz muvaffaqiyatli saqlansa `final_audio_id` → oldingi va hozirgi yozuvni navbat bilan, ularning yozilgan vaqtlarini ko‘rsatib eshittirish; xayoliy AI ball bermaslik.
- Bir xil matn bilan solishtirish tavsiya, lekin **maxsus aniq birinchi/final matn hali tasdiqlanmagan**. Tanlash qarori talab qilsin; oldingi audio qanday matndan olinganini (consent bilan) biriktirib saqlash mumkin.

## Bildirishnoma
Kuniga ikki marta mahalliy notification, faqat foydalanuvchi ruxsat bersa; vaqtni foydalanuvchi sozlaydi (oldindan bir xil soat majburiy qaror emas). Telefon OS reminder cheklovlarini tekshir; offline ishlashi, permission denied, timezone/time change, reboot.

## Shaxsiy yozuvni o‘chirish
Dastlabki UX istagi: bazaviy audio kurs oxirigacha oddiy “o‘chirish” tugmasi bilan yo‘q qilinmaydi. Biroq shaxsiy ma'lumotlarini o‘chirish/akkauntni bekor qilish imkoniyati va qonuniy huquqlar bloklanmasin. Maxsus recovery path, consent va remove-all-data oqimi ishlab chiqilsin.
