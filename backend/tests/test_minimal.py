import hmac
import json
import time
from urllib.parse import urlencode

import pgserver
import psycopg
from fastapi.testclient import TestClient

from backend import mini


def signed(uid, name="Ali"):
    fields = {
        "auth_date": str(int(time.time())),
        "user": json.dumps({"id": uid, "first_name": name}),
    }
    key = hmac.digest(b"WebAppData", b"test-token", "sha256")
    fields["hash"] = hmac.digest(
        key, "\n".join(f"{k}={v}" for k, v in fields.items()).encode(), "sha256"
    ).hex()
    return {"X-Telegram-Init-Data": urlencode(fields)}


def test_isolation_and_replay(tmp_path, monkeypatch):
    with pgserver.get_server(tmp_path / "db") as pg:
        monkeypatch.setenv("DATABASE_URL", pg.get_uri())
        monkeypatch.setenv("TELEGRAM_BOT_TOKEN", "test-token")
        monkeypatch.setenv("MINI_WEB_ORIGIN", "https://test.pages.dev")
        with psycopg.connect(pg.get_uri()) as db:
            for _ in range(2):
                db.execute(mini.Path(mini.__file__).with_name("mini.sql").read_text())
        with TestClient(mini.create_app()) as c:
            boot = "/mini-api/bootstrap"
            me = "/mini-api/me"
            assert c.post(boot).status_code == 401
            assert (
                c.post(
                    boot,
                    headers={
                        "X-Telegram-Init-Data": signed(99)["X-Telegram-Init-Data"] + "0"
                    },
                ).status_code
                == 401
            )
            assert c.post(boot, headers=signed(1)).json()["progress"] == {}
            assert (
                c.patch(me, headers=signed(1), json={"telegram_user_id": 2}).status_code
                == 422
            )
            changes = [
                {
                    "kind": k,
                    "group": g,
                    "item": next(iter(mini.CATALOG[k][g])),
                    "status": "completed",
                }
                for k, g in [("course", "first"), ("workshop", "facts")]
            ]
            for _ in range(2):
                res = c.patch(
                    me, headers=signed(1), json={"bio": "Test", "changes": changes}
                )
                assert res.status_code == 200
                assert len(res.json()["progress"]) == 2
            changes[0]["status"] = "in_progress"
            assert set(
                c.patch(me, headers=signed(1), json={"changes": changes})
                .json()["progress"]
                .values()
            ) == {"completed"}
            a = c.post(boot, headers=signed(1, "New")).json()
            assert a["first_name"] == "New" and a["bio"] == "Test"
            assert c.post(boot, headers=signed(2)).json()["progress"] == {}
            assert c.get("/mini-api/community").status_code == 404
            assert (
                c.options(
                    me,
                    headers={
                        "Origin": "https://test.pages.dev",
                        "Access-Control-Request-Method": "PATCH",
                        "Access-Control-Request-Headers": "X-Telegram-Init-Data",
                    },
                ).status_code
                == 200
            )
        with psycopg.connect(pg.get_uri()) as db:
            assert db.execute(
                "SELECT count(*) FROM account_core.telegram_users"
            ).fetchone() == (2,)
