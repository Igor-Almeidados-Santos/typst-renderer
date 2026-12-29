from __future__ import annotations

import shutil

import pytest

fastapi = pytest.importorskip("fastapi")
pytest.importorskip("httpx")

from fastapi.testclient import TestClient

from app.main import app
from tests.test_custom_theme import BROKEN_SYNTAX_CUSTOM_THEME, VALID_CUSTOM_THEME


def test_health_and_templates():
    client = TestClient(app)
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}

    tpl = client.get("/templates")
    assert tpl.status_code == 200
    assert tpl.json()["default"] == "livro_tecnico_v2"
    assert len(tpl.json()["themes"]) == 15

    themes_resp = client.get("/themes")
    assert themes_resp.status_code == 200
    assert len(themes_resp.json()["themes"]) == 15
    assert "tech_06_systems_dossier" in themes_resp.json()["themes"]
    assert "gen_05_mythic_codex" in themes_resp.json()["themes"]


def test_chatgpt_endpoint_removed():
    client = TestClient(app)
    resp = client.post("/upload-cover-openai", json={"openaiFileIdRefs": []})
    assert resp.status_code == 404


def test_api_key_enforcement(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("API_KEY", "chave-secreta")
    client = TestClient(app)

    resp = client.post(
        "/render-pdf",
        json={"template_id": "livro_tecnico_v2", "document": {"metadata": {}, "content": []}},
    )
    assert resp.status_code == 401


def test_wrapped_rejects_malicious_custom_theme_with_422():
    client = TestClient(app)
    resp = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": {
                    "metadata": {"book_title": "Sec Test", "author": "Almeida", "mode": "part"},
                    "content": [{"type": "paragraph", "text": "Ola"}],
                },
                "options": {
                    "custom_theme_typ": VALID_CUSTOM_THEME + '\n#let x = read("/etc/passwd")\n',
                },
            },
        },
    )
    assert resp.status_code == 422
    assert "segurança" in str(resp.json()["detail"]).lower()


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_wrapped_custom_theme_valid_error_422_and_fallback_200():
    client = TestClient(app)
    base_doc = {
        "metadata": {"book_title": "API Custom Theme", "author": "Almeida", "mode": "part"},
        "content": [{"type": "paragraph", "text": "Texto com `codigo` e **negrito**."}],
    }

    # 1) Sem custom_theme_typ -> 200 OK retrocompativel
    r_default = client.post(
        "/render-pdf-wrapped",
        json={"template_id": "livro_tecnico_v2", "payload": {"document": base_doc}},
    )
    assert r_default.status_code == 200
    assert r_default.headers.get("X-Theme-Fallback") is None

    # 2) Com custom_theme_typ valido -> 200 OK
    r_custom = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {"custom_theme_typ": VALID_CUSTOM_THEME},
            },
        },
    )
    assert r_custom.status_code == 200
    assert r_custom.headers.get("X-Theme-Fallback") is None

    # 3) Erro de sintaxe + fallback=false -> 422 com typst_stderr
    r_err = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {
                    "custom_theme_typ": BROKEN_SYNTAX_CUSTOM_THEME,
                    "fallback_to_default_theme": False,
                },
            },
        },
    )
    assert r_err.status_code == 422
    assert "typst_stderr" in r_err.json()["detail"]

    # 4) Erro de sintaxe + fallback=true -> 200 OK + X-Theme-Fallback: true + X-Theme-Error
    r_fb = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {
                    "custom_theme_typ": BROKEN_SYNTAX_CUSTOM_THEME,
                    "fallback_to_default_theme": True,
                },
            },
        },
    )
    assert r_fb.status_code == 200
    assert r_fb.headers.get("X-Theme-Fallback") == "true"
    assert r_fb.headers.get("X-Theme-Error")


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_wrapped_theme_id_selection_and_fallback():
    client = TestClient(app)
    base_doc = {
        "metadata": {"book_title": "API Theme ID", "author": "Almeida", "mode": "part"},
        "content": [{"type": "paragraph", "text": "Texto com `theme_id`."}],
    }

    r_ok = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {"paper_size": "A4", "theme_id": "tech_06_systems_dossier"},
            },
        },
    )
    assert r_ok.status_code == 200
    assert r_ok.headers.get("X-Theme-Fallback") is None

    r_bad = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {"theme_id": "nao_existe", "fallback_to_default_theme": False},
            },
        },
    )
    assert r_bad.status_code == 422

    r_fb = client.post(
        "/render-pdf-wrapped",
        json={
            "template_id": "livro_tecnico_v2",
            "payload": {
                "document": base_doc,
                "options": {"theme_id": "nao_existe", "fallback_to_default_theme": True},
            },
        },
    )
    assert r_fb.status_code == 200
    assert r_fb.headers.get("X-Theme-Fallback") == "true"
    assert r_fb.headers.get("X-Theme-Error")
