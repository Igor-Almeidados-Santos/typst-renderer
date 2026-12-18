from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from types import SimpleNamespace

import pytest

from app.config import get_settings, load_dotenv_file
from app.image_provider import LocalProceduralCoverImageProvider, OpenAIImageAPIProvider
from app.renderer import (
    FONTS_DIR,
    JOBS_DIR,
    _build_code_segments,
    _normalize_font_family,
    parse_inline_runs,
    render_typst,
)
from app.security import UnsafeURLError, validate_external_url, verify_api_key


def test_dotenv_loading_and_settings(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    env_file = tmp_path / ".env"
    env_file.write_text(
        "PUBLIC_BASE_URL=http://127.0.0.1:9000/\n"
        "API_KEY=segredo-teste\n"
        "TYPST_TIMEOUT_SECONDS=50\n"
        "CLEANUP_SUCCESSFUL_JOBS=false\n",
        encoding="utf-8",
    )
    for var in ["PUBLIC_BASE_URL", "API_KEY", "TYPST_TIMEOUT_SECONDS", "CLEANUP_SUCCESSFUL_JOBS"]:
        monkeypatch.delenv(var, raising=False)

    loaded = load_dotenv_file(env_file, override=True)
    assert loaded["API_KEY"] == "segredo-teste"

    settings = get_settings(env_file)
    assert settings.normalized_public_base_url == "http://127.0.0.1:9000"
    assert settings.api_key == "segredo-teste"
    assert settings.typst_timeout_seconds == 50
    assert settings.cleanup_successful_jobs is False


def test_ssrf_blocks_private_and_non_http_urls():
    blocked = [
        "file:///etc/passwd",
        "http://127.0.0.1:8000/secret",
        "http://localhost/admin",
        "http://169.254.169.254/latest/meta-data/",
        "http://10.0.0.1/internal",
        "http://192.168.1.10/router",
        "http://[::1]/loopback",
    ]
    for url in blocked:
        with pytest.raises(UnsafeURLError):
            validate_external_url(url, allow_private=False)

    assert validate_external_url("http://127.0.0.1:8000/ok", allow_private=True) == "http://127.0.0.1:8000/ok"
    assert verify_api_key("abc", "abc") is True
    assert verify_api_key("xyz", "abc") is False
    assert verify_api_key(None, "") is True


def test_font_normalization_preserves_editorial_roles():
    assert _normalize_font_family("Inter", role="title") == "IBM Plex Sans"
    assert _normalize_font_family("Source Serif 4", role="body") == "IBM Plex Serif"
    assert _normalize_font_family("JetBrains Mono", role="mono") == "IBM Plex Mono"
    assert _normalize_font_family(None, role="title") == "IBM Plex Sans"
    assert _normalize_font_family(None, role="body") == "IBM Plex Serif"
    assert _normalize_font_family(None, role="mono") == "IBM Plex Mono"


def test_parse_inline_runs():
    runs = parse_inline_runs("Texto **negrito**, *italico*, ***ambos*** e `codigo()`.")
    assert runs == [
        {"kind": "text", "text": "Texto "},
        {"kind": "bold", "text": "negrito"},
        {"kind": "text", "text": ", "},
        {"kind": "italic", "text": "italico"},
        {"kind": "text", "text": ", "},
        {"kind": "bold_italic", "text": "ambos"},
        {"kind": "text", "text": " e "},
        {"kind": "code", "text": "codigo()"},
        {"kind": "text", "text": "."},
    ]


def test_multi_language_syntax_highlighting():
    py_segs = _build_code_segments("python", "@app.get('/x')\ndef foo(): return 42")
    assert any(seg["kind"] == "decorator" for seg in py_segs[0])
    assert any(seg["kind"] == "keyword" and seg["text"] == "def" for seg in py_segs[1])

    sql_segs = _build_code_segments("sql", "SELECT count(id) FROM orders WHERE total > 10;")
    assert any(seg["kind"] == "keyword" and seg["text"] == "SELECT" for seg in sql_segs[0])

    json_segs = _build_code_segments("json", '{"active": true, "count": 5}')
    assert any(seg["kind"] == "keyword" and seg["text"] == "true" for seg in json_segs[0])


def test_openai_provider_uses_generations_endpoint_and_local_generates_png():
    provider = OpenAIImageAPIProvider(api_key="sk-test", base_url="https://api.openai.com")
    assert provider.endpoint_url == "https://api.openai.com/v1/images/generations"

    @dataclass
    class _Palette:
        brand_primary: str = "#1E3A8A"
        brand_secondary: str = "#0F766E"
        brand_accent: str = "#F59E0B"
        brand_ink: str = "#0B1220"
        brand_muted: str = "#475569"
        brand_line: str = "#CBD5E1"
        brand_tint: str = "#F1F5F9"

    @dataclass
    class _Req:
        book_title: str = "Demo"
        subtitle: str = "Sub"
        visual_concept: str = "editorial"
        illustration_brief: str = "geometric"
        palette: _Palette = None  # type: ignore
        style_keywords: list[str] = None  # type: ignore
        aspect_ratio: str = "2:3"

    req = _Req(palette=_Palette(), style_keywords=["clean"])
    png_bytes, mime = LocalProceduralCoverImageProvider().generate(req, "prompt")
    assert mime == "image/png"
    assert png_bytes.startswith(b"\x89PNG\r\n\x1a\n")


def test_render_typst_passes_font_path_extracts_svg_and_cleans_job(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    captured: dict[str, object] = {}

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        captured["cmd"] = cmd
        captured["cwd"] = Path(cwd)
        input_data = json.loads((Path(cwd) / "input.json").read_text(encoding="utf-8"))
        captured["input"] = input_data
        captured["svg_exists"] = (Path(cwd) / "media_1.svg").exists()
        # Cria PDF minimo valido
        (Path(cwd) / "output.pdf").write_bytes(b"%PDF-1.4\n%%EOF\n")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    doc = {
        "metadata": {
            "book_title": "Livro Teste",
            "author": "Almeida",
            "mode": "part",
            "chapter_number": 1,
            "part_number": 1,
            "font_title": "Inter",
            "font_body": "Source Serif 4",
            "font_mono": "JetBrains Mono",
            "brand_primary": "#1E3A8A",
        },
        "content": [
            {"type": "paragraph", "text": "Uso de **negrito** e `codigo`."},
            {"type": "diagram", "caption": "Fluxo", "svg": "<svg><rect width='10' height='10'/></svg>"},
        ],
    }

    out_pdf = tmp_path / "out.pdf"
    result_path, warnings = render_typst(
        "livro_tecnico_v2",
        doc,
        pdf_standard="1.7",
        paper_size="6x9",
        output_path=out_pdf,
        cleanup_job=True,
    )

    assert warnings == []
    assert Path(result_path).exists()
    cmd = captured["cmd"]
    assert "--font-path" in cmd
    assert str(FONTS_DIR) in cmd
    assert "--pdf-standard" in cmd
    assert "1.7" in cmd
    assert captured["svg_exists"] is True

    input_json = captured["input"]
    assert input_json["options"]["paper_size"] == "6x9"
    assert input_json["metadata"]["font_title"] == "IBM Plex Sans"
    assert input_json["metadata"]["font_body"] == "IBM Plex Serif"
    assert input_json["metadata"]["font_mono"] == "IBM Plex Mono"
    assert input_json["metadata"]["brand_primary"] == [30, 58, 138]
    assert input_json["content"][1]["resolved_path"] == "media_1.svg"
    # SVG bruto removido de input.json para manter o JSON leve em livros grandes
    assert "svg" not in input_json["content"][1]

    # Job foi limpo automaticamente em sucesso
    assert not captured["cwd"].exists()


def test_large_book_mode_scales_timeout_and_writes_compact_json(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    captured: dict[str, object] = {}

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        captured["timeout"] = timeout
        raw_text = (Path(cwd) / "input.json").read_text(encoding="utf-8")
        captured["is_compact"] = "\n" not in raw_text
        (Path(cwd) / "output.pdf").write_bytes(b"%PDF-1.4\n%%EOF\n")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    big_book = {
        "metadata": {"book_title": "Livro Grande", "author": "Almeida", "mode": "book"},
        "parts": [
            {
                "metadata": {"chapter_number": i // 5 + 1, "part_number": i % 5 + 1, "part_title": f"Parte {i}"},
                "content": [{"type": "paragraph", "text": f"Texto da parte {i}."}],
            }
            for i in range(40)
        ],
    }

    render_typst("livro_tecnico_v2", big_book, output_path=tmp_path / "big.pdf", cleanup_job=True)
    assert captured["is_compact"] is True
    # 60 + 40*5 = 260s automaticamente para 40 partes
    assert captured["timeout"] == 260


def test_render_typst_preserves_job_directory_on_failure(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    captured_cwd: list[Path] = []

    def fake_fail(cmd, cwd, capture_output, text, check, timeout):
        captured_cwd.append(Path(cwd))
        return SimpleNamespace(returncode=1, stdout="", stderr="syntax error in template")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_fail)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    doc = {"metadata": {"book_title": "Falha", "author": "Almeida", "mode": "part"}, "content": []}

    with pytest.raises(RuntimeError, match="job preservado em"):
        render_typst("livro_tecnico_v2", doc, cleanup_job=True)

    assert len(captured_cwd) == 1
    assert captured_cwd[0].exists()
