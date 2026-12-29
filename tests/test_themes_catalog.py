from __future__ import annotations

import base64
import json
import re
import shutil
import struct
import subprocess
import zlib
from pathlib import Path

import pytest

from app.book_builder import build_book
from app.renderer import THEMES_DIR, list_themes, render_typst_detailed
from app.security import ThemeValidationError, validate_custom_theme
from tests.test_custom_theme import VALID_CUSTOM_THEME

EXPECTED_THEMES = [
    "gen_01_classic_literary",
    "gen_02_executive_brief",
    "gen_03_chronicle_archive",
    "gen_04_practical_atlas",
    "gen_05_mythic_codex",
    "tech_01_swiss_blueprint",
    "tech_02_terminal_manual",
    "tech_03_code_atelier",
    "tech_04_academic_monograph",
    "tech_05_field_handbook",
    "tech_06_systems_dossier",
    "tech_07_cyber_warroom",
    "tech_08_data_lab",
    "tech_09_product_studio",
    "tech_10_dev_cookbook",
]

SIMPLE_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="90" viewBox="0 0 320 90">'
    '<rect x="6" y="14" width="110" height="60" rx="6" fill="#0F172A"/>'
    '<text x="61" y="49" fill="#FFFFFF" font-size="13" text-anchor="middle">Origem</text>'
    '<line x1="116" y1="44" x2="198" y2="44" stroke="#0D9488" stroke-width="3"/>'
    '<rect x="200" y="14" width="110" height="60" rx="6" fill="#0D9488"/>'
    '<text x="255" y="49" fill="#FFFFFF" font-size="13" text-anchor="middle">Destino</text>'
    "</svg>"
)


def _make_png_bytes(width: int = 16, height: int = 16, rgb: tuple[int, int, int] = (20, 48, 84)) -> bytes:
    """Gera um PNG valido minimalista (sem depender de Pillow)."""
    raw_rows = b"".join(b"\x00" + bytes(rgb) * width for _ in range(height))

    def _chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + _chunk(b"IHDR", ihdr)
        + _chunk(b"IDAT", zlib.compress(raw_rows))
        + _chunk(b"IEND", b"")
    )


COVER_B64 = base64.b64encode(_make_png_bytes()).decode("ascii")


def _build_full_book_doc(theme_id: str) -> dict:
    long_code = "\n".join(
        f"def passo_{i:02d}(valor: int) -> int: return valor + {i}  # linha longa de teste"
        for i in range(1, 26)
    )
    return {
        "metadata": {
            "book_title": f"Livro Editorial `{theme_id}`",
            "subtitle": "Subtitulo com **negrito**, *italico* e `inline_code`",
            "author": "Almeida",
            "edition": "1ª Edição",
            "level": "Intermediário",
            "date": "2026",
            "category": "Engenharia & Conhecimento",
            "blurb": "Resumo de capa com **destaque *aninhado*** e `comando`.",
            "bullets": [
                "Item 1 com `git status` preservado",
                "Item 2 com **modelo *mental* claro**",
            ],
            "brand_primary": "#1E3A5F",
            "brand_secondary": "#2B6CB0",
            "brand_accent": "#D97706",
            "brand_ink": "#0F172A",
            "brand_muted": "#475569",
            "brand_line": "#CBD5E1",
            "brand_tint": "#F1F5F9",
            "brand_paper": "#FFFFFF",
            "cover_overlay_alpha": 165,
            "cover_image_base64": COVER_B64,
            "mode": "book",
            "include_toc": True,
        },
        "parts": [
            {
                "metadata": {
                    "chapter_number": 1,
                    "chapter_title": "Fundamentos com `arquitetura`",
                    "chapter_summary": "Resumo do capitulo com **conceitos *essenciais***.",
                    "epigraph": "A simplicidade e a sofisticacao maxima.",
                    "epigraph_author": "Autor Exemplo",
                    "learning_objectives": [
                        "Dominar `pipeline` e **fluxos *seguros***",
                        "Avaliar trade-offs em tabelas e diagramas",
                    ],
                    "prerequisites": ["Noções básicas de CLI"],
                    "estimated_minutes": 45,
                    "part_number": 1,
                    "part_title": "Primeira Parte com `codigo`",
                    "part_summary": "Visao pratica com `exemplo` e *contexto*.",
                    "show_chapter_cover": True,
                    "show_part_outline": True,
                },
                "content": [
                    {"type": "heading", "level": 1, "text": "1.1 Arquitetura e `estado`"},
                    {
                        "type": "paragraph",
                        "text": "Paragrafo com **Entrar em *detached HEAD*:** rode `git switch -c resgate` agora.",
                    },
                    {"type": "heading", "level": 2, "text": "1.1.1 Detalhes com `metrics`"},
                    {
                        "type": "callout",
                        "kind": "problema",
                        "title": "Falha em `deploy` silencioso",
                        "text": "Detecte desvios antes de aplicar `git push`.",
                    },
                    {
                        "type": "callout",
                        "kind": "erro_comum",
                        "title": "Ignorar `logs`",
                        "text": "Sempre audite o retorno completo.",
                    },
                    {
                        "type": "code",
                        "lang": "python",
                        "title": "Exemplo curto",
                        "caption": "Bloco curto nao quebravel com destaque na linha 2.",
                        "highlight_lines": [2],
                        "content": "def saudar(nome: str) -> str:\n    return f'Ola, {nome}!'\nprint(saudar('mundo'))",
                    },
                    {
                        "type": "code",
                        "lang": "python",
                        "title": "Exemplo longo (>22 linhas)",
                        "caption": "Bloco longo com breakable automatico.",
                        "highlight_lines": [1, 12],
                        "content": long_code,
                    },
                    {
                        "type": "table",
                        "caption": "Comparativo de abordagens com `metricas`",
                        "columns": ["Criterio", "Abordagem A", "Abordagem B"],
                        "rows": [
                            ["Latencia", "`12ms`", "`48ms`"],
                            ["Confiabilidade", "**Alta**", "*Media*"],
                        ],
                    },
                    {
                        "type": "diagram",
                        "title": "Fluxo de dados",
                        "caption": "Diagrama vetorial SVG embutido.",
                        "svg": SIMPLE_SVG,
                    },
                    {
                        "type": "quote",
                        "text": "Medir e a base de toda **engenharia *seria***.",
                        "author": "Relatorio Tecnico, 2026",
                    },
                    {
                        "type": "checklist",
                        "title": "Checklist de `release`",
                        "items": [
                            "Rodou `pytest` sem erros?",
                            "Validou **todos os *artefatos***?",
                        ],
                    },
                    {
                        "type": "key_takeaways",
                        "title": "Pontos-chave da parte",
                        "items": [
                            "Use `palette(meta)` para cores 100% dinamicas.",
                            "Mantenha blocos de codigo com `hyphenate: false`.",
                        ],
                    },
                ],
            }
        ],
    }


def test_list_themes_returns_all_15_themes():
    themes = list_themes()
    assert themes == EXPECTED_THEMES
    assert len(themes) == 15


@pytest.mark.parametrize("theme_id", EXPECTED_THEMES)
def test_theme_static_guardrails(theme_id: str):
    path = THEMES_DIR / f"{theme_id}.typ"
    assert path.exists(), f"Arquivo ausente: {path}"
    src = path.read_text(encoding="utf-8")

    # 1) Contrato das 11 funcoes + seguranca + limite de 64 KB
    validate_custom_theme(src)

    # 2) Importa helpers.typ e consome palette(meta) / paper-dims
    assert '#import "helpers.typ": *' in src
    assert "palette(meta)" in src
    assert "paper-dims(" in src

    # 3) Zero cores rgb(...) hardcoded e zero operador spread '..'
    assert not re.search(r"\brgb\s*\(", src), f"{theme_id} contem rgb(...) hardcoded"
    assert ".." not in src, f"{theme_id} contem operador '..'"

    # 4) Blindagens padrao obrigatorias
    assert "breakable: line-count > 22" in src or "breakable: code-line-count(block) > 22" in src
    assert "hyphenate: false" in src
    assert "outline(" in src
    assert "pagebreak(weak: true)" in src
    assert "render-rich(" in src
    assert "build-table(" in src


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
@pytest.mark.parametrize("theme_id", EXPECTED_THEMES)
def test_compile_all_15_themes_end_to_end(theme_id: str, tmp_path: Path):
    doc = _build_full_book_doc(theme_id)
    out_pdf = tmp_path / f"{theme_id}.pdf"

    res = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_pdf,
        paper_size="A4",
        theme_id=theme_id,
    )

    assert out_pdf.exists() and out_pdf.stat().st_size > 5_000
    assert res.headers == {}
    assert res.warnings == []

    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_pdf), "-"], text=True)
        assert "`" not in txt, f"Crase literal encontrada em {theme_id}"
        assert "**" not in txt, f"Asterisco duplo literal encontrado em {theme_id}"
        assert "\u00ad" not in txt, f"Soft hyphen encontrado em {theme_id}"
        assert "Entrar em detached HEAD:" in txt
        assert "git switch -c resgate" in txt


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
@pytest.mark.parametrize("theme_id", ["gen_01_classic_literary", "gen_05_mythic_codex"])
def test_literary_and_mythic_respect_empty_objectives_and_hidden_outline(theme_id: str, tmp_path: Path):
    doc = {
        "metadata": {
            "book_title": "Cronicas do Silencio",
            "subtitle": "Uma narrativa pura",
            "author": "Almeida",
            "mode": "part",
            "chapter_number": 1,
            "chapter_title": "O Primeiro Inverno",
            "epigraph": "Todo mapa guarda um territorio nao escrito.",
            "epigraph_author": "Cronista Antigo",
            "learning_objectives": [],
            "show_part_outline": False,
            "show_chapter_cover": True,
            "part_number": 1,
            "part_title": "Parte I",
        },
        "content": [
            {"type": "heading", "level": 1, "text": "Caminhos da Neve"},
            {"type": "paragraph", "text": "A noite desceu sobre o vale com *calma* e **silencio**."},
            {"type": "quote", "text": "Quem guarda a memoria guarda o reino.", "author": "Livro das Brumas"},
        ],
    }

    out_pdf = tmp_path / f"{theme_id}_minimal.pdf"
    res = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_pdf,
        paper_size="trade",
        theme_id=theme_id,
    )
    assert out_pdf.exists() and out_pdf.stat().st_size > 2_000
    assert res.warnings == []

    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_pdf), "-"], text=True)
        assert "Todo mapa guarda um territorio nao escrito." in txt
        assert "Objetivos de aprendizagem" not in txt
        assert "Nesta parte" not in txt


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_precedence_and_invalid_theme_id_fallback(tmp_path: Path):
    doc = {
        "metadata": {"book_title": "Precedencia", "author": "Almeida", "mode": "part"},
        "content": [
            {"type": "callout", "kind": "problema", "text": "Teste de precedencia."},
        ],
    }

    # 1) custom_theme_typ sobrescreve theme_id
    out_override = tmp_path / "override.pdf"
    res_override = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_override,
        theme_id="tech_06_systems_dossier",
        custom_theme_typ=VALID_CUSTOM_THEME,
    )
    assert out_override.exists()
    assert res_override.headers == {}
    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_override), "-"], text=True)
        assert "CUSTOM-CALLOUT: PROBLEMA REAL" in txt

    # 2) theme_id inexistente + fallback=False -> ThemeValidationError
    with pytest.raises(ThemeValidationError, match="nao encontrado"):
        render_typst_detailed(
            "livro_tecnico_v2",
            doc,
            output_path=tmp_path / "invalid.pdf",
            theme_id="tema_que_nao_existe",
            fallback_to_default_theme=False,
        )

    # 3) theme_id com path traversal -> ThemeValidationError
    with pytest.raises(ThemeValidationError, match="invalido"):
        render_typst_detailed(
            "livro_tecnico_v2",
            doc,
            output_path=tmp_path / "traversal.pdf",
            theme_id="../theme",
            fallback_to_default_theme=False,
        )

    # 4) theme_id inexistente + fallback=True -> compila tema padrao com headers
    out_fb = tmp_path / "fallback_theme_id.pdf"
    res_fb = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_fb,
        theme_id="tema_que_nao_existe",
        fallback_to_default_theme=True,
    )
    assert out_fb.exists() and out_fb.stat().st_size > 0
    assert res_fb.headers.get("X-Theme-Fallback") == "true"
    assert res_fb.headers.get("X-Theme-Error")


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_book_builder_uses_options_theme_id_and_cli_override(tmp_path: Path):
    book_dir = tmp_path / "livro_dossier"
    book_dir.mkdir()

    part_payload = {
        "template_id": "livro_tecnico_v2",
        "payload": {
            "document": {
                "metadata": {
                    "book_title": "Protocolos Criticos",
                    "author": "Almeida",
                    "mode": "part",
                    "chapter_number": 1,
                    "chapter_title": "Camada de Transporte",
                    "part_number": 1,
                    "part_title": "Maquina de Estados",
                },
                "content": [
                    {"type": "heading", "level": 1, "text": "1.1 Handshake"},
                    {"type": "paragraph", "text": "Detalhes de `SYN` e `ACK`."},
                ],
            },
            "options": {
                "paper_size": "A4",
                "theme_id": "tech_06_systems_dossier",
            },
        },
    }
    (book_dir / "01_cap1_parte1.json").write_text(json.dumps(part_payload), encoding="utf-8")

    # Respeita options.theme_id do JSON
    res = build_book(book_dir, unified_only=True)
    assert res.unified_pdf is not None and res.unified_pdf.exists()

    # Tambem permite override via argumento theme_id (--theme-id)
    out_dir = tmp_path / "override_out"
    res2 = build_book(
        book_dir,
        output_dir=out_dir,
        unified_only=True,
        theme_id="gen_02_executive_brief",
    )
    assert res2.unified_pdf is not None and res2.unified_pdf.exists()
