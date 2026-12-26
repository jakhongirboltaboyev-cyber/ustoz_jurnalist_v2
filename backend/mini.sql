CREATE SCHEMA IF NOT EXISTS account_core;
SET LOCAL search_path TO account_core;
CREATE TABLE IF NOT EXISTS telegram_users (
 id bigserial PRIMARY KEY,
 telegram_user_id bigint NOT NULL UNIQUE CHECK(telegram_user_id>0),
 first_name text NOT NULL DEFAULT '', last_name text NOT NULL DEFAULT '',
 username text NOT NULL DEFAULT '', photo_url text NOT NULL DEFAULT '',
 bio text NOT NULL DEFAULT '',
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 last_seen_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS course_progress (
 id bigserial PRIMARY KEY,
 telegram_user_id bigint NOT NULL REFERENCES telegram_users(telegram_user_id) ON DELETE CASCADE,
 course_id text NOT NULL, lesson_id text NOT NULL,
 status text NOT NULL CHECK(status IN ('not_started','in_progress','completed')),
 completed_at timestamptz, UNIQUE(telegram_user_id,course_id,lesson_id)
);
CREATE TABLE IF NOT EXISTS workshop_progress (
 id bigserial PRIMARY KEY,
 telegram_user_id bigint NOT NULL REFERENCES telegram_users(telegram_user_id) ON DELETE CASCADE,
 workshop_id text NOT NULL, item_id text NOT NULL,
 status text NOT NULL CHECK(status IN ('not_started','in_progress','completed')),
 completed_at timestamptz, UNIQUE(telegram_user_id,workshop_id,item_id)
);
