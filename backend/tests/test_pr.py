"""
Automated tests for PR Bo'limi backend endpoints.
Verifies authentication, truthful status reporting, proxy security, and task routing.
"""

import os
import pytest
from fastapi.testclient import TestClient
from backend.app import Base, create_app

@pytest.fixture
def client(tmp_path):
    def verify(token, aud):
        return {"sub": token, "aud": aud}
    url = "sqlite:///" + str(tmp_path / "test_pr.db")
    app = create_app(url, "test-audience", verify, testing=True)
    with TestClient(app, base_url="https://testserver") as c:
        yield c

def get_auth_header(client, user_id="test-pr-user"):
    r = client.post("/v1/auth/google", json={"id_token": user_id})
    assert r.status_code == 200
    token = r.json()["session_token"]
    return {"Authorization": f"Bearer {token}"}

def test_pr_status_truthful_without_model(client):
    """Status endpoint must truthfully report that no model is connected."""
    r = client.get("/v1/pr/status")
    assert r.status_code == 200
    data = r.json()
    assert data["available"] is True
    assert data["is_real_ai"] is False
    assert data["ai_mode"] == "mock_preview"
    assert "Qwen2.5" in data["message"]
    assert "press_release" in data["supported_tasks"]

def test_pr_generate_requires_auth(client):
    """PR generation must reject unauthenticated requests."""
    r = client.post("/v1/pr/generate", json={
        "task": "press_release",
        "input_text": "Qaror tafsilotlari"
    })
    assert r.status_code == 401

def test_pr_generate_press_release_latin(client):
    """Generates Latin press release with authorized session."""
    headers = get_auth_header(client)
    r = client.post("/v1/pr/generate", json={
        "task": "press_release",
        "script": "latin",
        "input_text": "Samarqandda yangi axborot markazi ochildi. 200 ta yangi ish o'rni yaratiladi."
    }, headers=headers)
    assert r.status_code == 200
    data = r.json()
    assert data["task"] == "press_release"
    assert data["script"] == "latin"
    assert "PRESS-RELIZ" in data["result"]
    assert "Samarqand" in data["result"]
    assert data["is_real_ai"] is False
    assert len(data["warnings"]) > 0

def test_pr_generate_crisis_statement_cyrillic(client):
    """Generates Cyrillic crisis statement with authorized session."""
    headers = get_auth_header(client)
    r = client.post("/v1/pr/generate", json={
        "task": "crisis_communication",
        "script": "cyrillic",
        "input_text": "Қурилишда кран қулади. Қурбонлар йўқ."
    }, headers=headers)
    assert r.status_code == 200
    data = r.json()
    assert data["task"] == "crisis_communication"
    assert data["script"] == "cyrillic"
    assert "РАСМИЙ МУНОСАБАТ" in data["result"]

def test_pr_generate_qa_preparation(client):
    """Generates Q&A prep for press conference."""
    headers = get_auth_header(client)
    r = client.post("/v1/pr/generate", json={
        "task": "qa_preparation",
        "script": "latin",
        "input_text": "Jamoat transporti tariflari yangilanmoqda."
    }, headers=headers)
    assert r.status_code == 200
    data = r.json()
    assert "SAVOL-JAVOB" in data["result"]

def test_pr_production_blocks_localhost_proxy(tmp_path):
    """In production (render-edge-https), localhost PR AI URL is rejected."""
    def verify(token, aud):
        return {"sub": token, "aud": aud}
    url = "sqlite:///" + str(tmp_path / "test_prod.db")

    os.environ["PR_AI_ENDPOINT"] = "http://localhost:8000"
    try:
        app = create_app(url, "test-audience", verify, testing=True, transport_policy="render-edge-https")
        with TestClient(app, base_url="https://testserver") as c:
            r = c.get("/v1/pr/status")
            assert r.status_code == 200
            data = r.json()
            assert data["available"] is False
            assert data["ai_mode"] == "invalid_config"
    finally:
        os.environ.pop("PR_AI_ENDPOINT", None)
