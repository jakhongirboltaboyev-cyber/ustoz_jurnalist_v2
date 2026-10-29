# Ma'lumot modeli: kod emas, kelishiladigan schema misoli

`lesson_progress`: account_key, lesson_id, viewed_at, completed_at, exercise_state.
`breathing_sessions`: id, account_key, started_at, completed_at, completed_cycles, elapsed_seconds.
`pronunciation_exercise_progress`: lesson_id=03, exercise_number (1..17), mode, attempted_at, user_completed.
`teleprompter_recordings`: id, account_key, type (`ordinary` | `baseline` | `final`), local_uri, format, duration_ms (<=600000), created_at, associated_script, consent_version.
`notiqlik_plan`: account_key, plan_start, reminder_times, permissions, completed_lessons.
`daily_practice`: day, slot (`am` | `pm`), completed_at, lesson/exercise association.

Privacy: local file uri never server visible by default. Account sign-out/guest migration must not silently overwrite old baseline. Crash-safe write; no duplicates in daily progress. Delete account/data request must be respected.
