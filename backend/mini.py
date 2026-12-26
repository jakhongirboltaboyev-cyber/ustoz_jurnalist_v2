"""Telegram-only profile and monotonic progress. Also runs independently on Neon."""

import json
import os
from pathlib import Path
from typing import Literal
from urllib.parse import urlsplit

import psycopg
from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from psycopg.rows import dict_row
from pydantic import BaseModel, ConfigDict, Field

from backend.telegram_auth import verify_telegram

CATALOG = json.loads(Path(__file__).with_name("mini_catalog.json").read_text())
TABLES = {
    "course": ("course_progress", "course_id", "lesson_id"),
    "workshop": ("workshop_progress", "workshop_id", "item_id"),
}


def launch(request: Request, response: Response):
    response.headers["Cache-Control"] = "private, no-store"
    try:
        return verify_telegram(
            request.headers.get("x-telegram-init-data", ""),
            os.getenv("TELEGRAM_BOT_TOKEN"),
        )
    except ValueError:
        raise HTTPException(401, "Telegram orqali qayta oching") from None


class Change(BaseModel):
    model_config = ConfigDict(extra="forbid")
    kind: Literal["course", "workshop"]
    group: str = Field(max_length=40)
    item: str = Field(max_length=80)
    status: Literal["in_progress", "completed"]


class Sync(BaseModel):
    model_config = ConfigDict(extra="forbid")
    bio: str | None = Field(None, max_length=500)
    changes: list[Change] = Field(default_factory=list, max_length=256)


def snapshot(db, uid):
    profile = db.execute(
        """SELECT telegram_user_id, first_name,last_name,username,photo_url,bio,last_seen_at
    FROM telegram_users WHERE telegram_user_id=%s""",
        (uid,),
    ).fetchone()
    if not profile:
        raise HTTPException(401)
    progress = {}
    for kind, (table, group, item) in TABLES.items():
        for rec in db.execute(
            f"SELECT {group},{item},status FROM {table} WHERE telegram_user_id=%s",
            (uid,),
        ):
            progress[f"{kind}/{rec[group]}/{rec[item]}"] = rec["status"]
    return {**profile, "progress": progress}


def register_mini(parent, database):
    app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
    parent.mount("/mini-api", app)
    origin = os.environ.get(
        "MINI_WEB_ORIGIN", "https://ustoz-jurnalist-mini.pages.dev"
    ).rstrip("/")
    if origin:
        app.add_middleware(
            CORSMiddleware,
            allow_origins=[origin],
            allow_methods=["POST", "PATCH"],
            allow_headers=["X-Telegram-Init-Data", "Content-Type"],
        )

    verified = Depends(launch)

    @app.post("/bootstrap")
    def bootstrap(user=verified, db=database):
        def value(key):
            v = user.get(key)
            return v.strip() if isinstance(v, str) else ""

        photo = value("photo_url")
        host = urlsplit(photo).hostname or ""
        if not photo.startswith("https://") or not (
            host == "t.me"
            or host.endswith((".telegram.org", ".telegram-cdn.org", ".t.me"))
        ):
            photo = ""
        db.execute(
            """INSERT INTO telegram_users(telegram_user_id,first_name,last_name,username,photo_url)
        VALUES(%s,%s,%s,%s,%s) ON CONFLICT(telegram_user_id) DO UPDATE SET
        first_name=excluded.first_name,last_name=excluded.last_name,username=excluded.username,
        photo_url=excluded.photo_url,updated_at=now(),last_seen_at=now()""",
            (
                user["id"],
                value("first_name"),
                value("last_name"),
                value("username"),
                photo,
            ),
        )
        return snapshot(db, user["id"])

    @app.patch("/me")
    def update(body: Sync, user=verified, db=database):
        uid = user["id"]
        if not db.execute(
            """UPDATE telegram_users SET bio=coalesce(%s,bio),updated_at=now(),last_seen_at=now()
            WHERE telegram_user_id=%s RETURNING id""",
            (body.bio.strip() if body.bio is not None else None, uid),
        ).fetchone():
            raise HTTPException(401)
        for c in body.changes:
            items = CATALOG[c.kind].get(c.group)
            opened = (
                c.kind == "course" and c.item == "@course" and c.status == "in_progress"
            )
            if not items or (not opened and c.item not in items):
                raise HTTPException(422, "Unknown activity")
            table, group, item = TABLES[c.kind]
            db.execute(
                f"""INSERT INTO {table}(telegram_user_id,{group},{item},status,completed_at)
              VALUES(%s,%s,%s,%s,CASE WHEN %s THEN now() END)
              ON CONFLICT(telegram_user_id,{group},{item}) DO UPDATE
              SET status=excluded.status,completed_at=excluded.completed_at
              WHERE {table}.status!='completed'""",
                (uid, c.group, c.item, c.status, c.status == "completed"),
            )
        return snapshot(db, uid)


def connection():
    url = os.environ["DATABASE_URL"].replace(
        "postgresql+psycopg://", "postgresql://", 1
    )
    return psycopg.connect(url, row_factory=dict_row, connect_timeout=10)


def database():
    with connection() as db:
        db.execute("SET LOCAL search_path TO account_core")
        yield db


def create_app():
    app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
    register_mini(app, Depends(database))
    return app


if __name__ == "__main__":
    with connection() as db:
        db.execute(Path(__file__).with_name("mini.sql").read_text())
