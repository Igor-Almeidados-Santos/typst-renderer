from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

from app.book_builder import build_book
from app.image_provider import LocalProceduralCoverImageProvider


def _make_real_png(path: Path) -> None:
    from dataclasses import dataclass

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
        book_title: str = "Git na Prática"
        subtitle: str = "Guia técnico"
        visual_concept: str = "editorial"
        illustration_brief: str = "geometric"
        palette: _Palette = None  # type: ignore
        style_keywords: list[str] = None  # type: ignore
        aspect_ratio: str = "2:3"

    png_bytes, _ = LocalProceduralCoverImageProvider().generate(
        _Req(palette=_Palette(), style_keywords=["clean"]),
        "prompt",
    )
    path.write_bytes(png_bytes)


def test_gemini_payload_aliases_compile_cleanly_end_to_end(tmp_path: Path):
    """Testa todos os 4 bugs reportados em payloads reais gerados pelo Gemini:
    1) code com `language` + `code` (em vez de `lang` + `content`) + diagrama ASCII
    2) table com `headers` (em vez de `columns`)
    3) headings manuais `1.1`, `1.2` sem gerar `0.0.0.1.`
    4) capa PNG auto-detectada (`capa_git.png`) realmente embutida na pagina 1
    """
    book_dir = tmp_path / "livro_git"
    book_dir.mkdir()
    _make_real_png(book_dir / "capa_git.png")

    cover_doc = {
        "metadata": {
            "book_title": "Git e GitHub na Prática",
            "subtitle": "Fluxos profissionais sem medo de perder código",
            "author": "Almeida",
            "date": "2026",
            "edition": "Edição 1",
            "mode": "cover",
            "cover_overlay_alpha": 160,
            "heading_numbering": None,
        },
        "content": [],
    }
    part1_doc = {
        "metadata": {
            "book_title": "Git e GitHub na Prática",
            "author": "Almeida",
            "mode": "part",
            "chapter_number": 1,
            "chapter_title": "Fundamentos e as 3 Áreas",
            "part_number": 1,
            "part_title": "Working Tree, Staging e Repositório",
            "reading_time": "~60 min",
            "prerequisites": "Terminal básico (cd, ls, mkdir).",
        },
        "content": [
            {"type": "heading", "level": 1, "text": "1.1 As três áreas do Git"},
            {
                "type": "paragraph",
                "text": "Use `git status` e **nunca** confunda `Working Tree` com *Staging Area*.",
            },
            {
                "type": "code",
                "language": "bash",
                "title": "Fluxo básico",
                "theme": "dark",
                "code": "git init\ngit add index.js\ngit commit -m \"feat: inicio\"",
            },
            {
                "type": "diagram",
                "title": "As 3 Áreas do Git",
                "caption": "Fluxo entre Working Tree, Staging e Commit",
                "code": "[Working Tree] --(git add)--> [Staging Area] --(git commit)--> [Repository]",
            },
            {
                "type": "heading",
                "level": 2,
                "text": "1.2 Comparativo de comandos",
            },
            {
                "type": "table",
                "caption": "Comandos essenciais",
                "headers": ["Comando", "Ação"],
                "rows": [
                    ["`git status`", "Mostra estado atual"],
                    ["`git log --oneline`", "Exibe histórico compacto"],
                ],
            },
            {
                "type": "callout",
                "kind": "erro",
                "title": "Committar direto sem revisar o diff",
                "text": "Rode `git diff --staged` antes de confirmar.",
            },
            {
                "type": "callout",
                "kind": "tradeoff",
                "title": "Merge vs Rebase",
                "text": "Merge preserva o grafo real; rebase lineariza o histórico.",
            },
        ],
    }

    (book_dir / "00_cover.json").write_text(json.dumps(cover_doc), encoding="utf-8")
    (book_dir / "cap01_parte1.json").write_text(json.dumps(part1_doc), encoding="utf-8")

    if shutil.which("typst") is None:
        pytest.skip("typst CLI nao disponivel no PATH para teste E2E real")

    report = build_book(book_dir)
    assert report.ok, f"Erros de compilacao: {report.errors}"
    assert report.warnings == [], f"Warnings inesperados: {report.warnings}"
    assert report.unified_pdf is not None and report.unified_pdf.exists()
    assert report.unified_pdf.parent == book_dir

    # Verifica imagem real embutida na pagina 1 (capa) via pikepdf
    import pikepdf

    with pikepdf.open(report.unified_pdf) as pdf:
        page1 = pdf.pages[0]
        xobjs = page1.get("/Resources", {}).get("/XObject", {})
        assert len(xobjs) >= 1, "Capa deve conter imagem PNG embutida na pagina 1"

    # Verifica texto extraido via pdftotext (se instalado)
    if shutil.which("pdftotext"):
        txt = subprocess.check_output(
            ["pdftotext", str(report.unified_pdf), "-"],
            text=True,
        )
        assert "Tabela omitida" not in txt
        assert "0.0.0.1" not in txt
        assert "1.1 As três áreas do Git" in txt
        assert "git commit" in txt
        assert "BASH" in txt
        assert "[Working Tree]" in txt
        assert "Mídia indisponível" not in txt
        assert "TRADE-OFF" in txt
        assert "ERRO COMUM" in txt
