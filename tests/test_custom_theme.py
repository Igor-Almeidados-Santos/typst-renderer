from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest

from app.renderer import TEMPLATES_DIR, render_typst_detailed
from app.security import (
    CustomThemeCompileError,
    MAX_THEME_BYTES,
    ThemeValidationError,
    validate_custom_theme,
)

VALID_CUSTOM_THEME = """#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper)
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  body
}

#let render-cover(meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  set page(width: dims.width, height: dims.height, margin: 0mm)
  grid(
    columns: (42%, 58%),
    rect(width: 100%, height: 100%, fill: p.primary)[
      #pad(14mm)[
        #text(font: p.font_title, size: 9pt, weight: "bold", fill: p.accent)[TEMA SPLIT CUSTOMIZADO]
        #v(8mm)
        #text(font: p.font_title, size: 22pt, weight: "bold", fill: white)[#render-rich(meta.at("book_title", default: ""), meta: meta, dark: true)]
      ]
    ],
    rect(width: 100%, height: 100%, fill: p.tint)[
      #pad(14mm)[
        #text(font: p.font_body, size: 11pt, fill: p.ink)[#render-rich(meta.at("subtitle", default: ""), meta: meta)]
      ]
    ],
  )
  pagebreak(weak: true)
}

#let render-toc(meta, content) = {
  text(size: 18pt, weight: "bold")[Sumário Custom]
  outline(title: none)
  pagebreak(weak: true)
}

#let render-part-opening(meta, content) = {
  let p = palette(meta)
  block(fill: p.tint, inset: 10pt, radius: 0pt)[
    #text(font: p.font_heading, size: 15pt, weight: "bold", fill: p.primary)[#render-rich(meta.at("part_title", default: ""), meta: meta)]
  ]
}

#let render-callout(block, meta) = {
  let cm = callout-meta(block.at("kind", default: "nota"), meta)
  std.block(width: 100%, fill: cm.bg, stroke: (left: 4pt + cm.color), inset: 10pt, radius: 0pt)[
    #text(weight: "bold", fill: cm.color)[CUSTOM-CALLOUT: #cm.label]
    #v(3pt)
    #render-rich(block.at("text", default: ""), meta: meta)
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  std.block(width: 100%, fill: p.code_bg, inset: 8pt, radius: 0pt)[
    #render-code-lines(block, meta)
  ]
}

#let render-table(block, meta) = {
  let cols = block.at("columns", default: ())
  let rows = block.at("rows", default: ())
  table(columns: cols.len(), ..cols.map(c => strong(render-rich(c, meta: meta))), ..rows.flatten().map(cell => render-rich(cell, meta: meta)))
}

#let render-diagram(block, meta) = {
  figure(caption: block.at("caption", default: none), render-diagram-graphic(block))
}

#let render-checklist(block, meta) = {
  std.block(width: 100%, inset: 8pt, stroke: 1pt + rgb(0x0D, 0x94, 0x88), radius: 0pt)[
    #for item in block.at("items", default: ()) [
      - #render-rich(item, meta: meta)
    ]
  ]
}

#let render-key-takeaways(block, meta) = {
  std.block(width: 100%, inset: 8pt, radius: 0pt)[
    #render-rich(block.at("text", default: ""), meta: meta)
  ]
}

#let render-quote(block, meta) = {
  emph(render-rich(block.at("text", default: ""), meta: meta))
}
"""

BROKEN_SYNTAX_CUSTOM_THEME = VALID_CUSTOM_THEME + "\n#let quebra() = { ( }\n"


def test_validate_custom_theme_security_and_contract():
    validate_custom_theme(VALID_CUSTOM_THEME)

    # Limite de 64 KB
    oversized = VALID_CUSTOM_THEME + ("// " + "a" * (MAX_THEME_BYTES + 100))
    with pytest.raises(ThemeValidationError, match="64 KB"):
        validate_custom_theme(oversized)

    # Padroes proibidos
    malicious_samples = [
        VALID_CUSTOM_THEME + '\n#let x = read("/etc/passwd")\n',
        VALID_CUSTOM_THEME + '\n#let x = json("../secrets.json")\n',
        VALID_CUSTOM_THEME + '\n#include "outro.typ"\n',
        VALID_CUSTOM_THEME + '\n#import "outro.typ": *\n',
        VALID_CUSTOM_THEME + '\n#let p = "/etc/hosts"\n',
        VALID_CUSTOM_THEME + '\n#let p = "C:\\\\Windows\\\\win.ini"\n',
    ]
    for bad in malicious_samples:
        with pytest.raises(ThemeValidationError, match="segurança"):
            validate_custom_theme(bad)

    # Funcoes obrigatorias faltando
    with pytest.raises(ThemeValidationError, match="funções obrigatórias"):
        validate_custom_theme('#import "helpers.typ": *\n#let render-cover(meta) = [ok]\n')


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_custom_theme_compiles_without_mutating_default_and_passes_root(tmp_path: Path):
    default_theme_path = TEMPLATES_DIR / "livro_tecnico_v2" / "theme.typ"
    original_default_bytes = default_theme_path.read_bytes()

    doc = {
        "metadata": {
            "book_title": "Livro com Tema Custom",
            "subtitle": "Subtítulo com `git status`",
            "author": "Almeida",
            "mode": "part",
            "chapter_number": 1,
            "part_number": 1,
            "part_title": "Parte com `git diff`",
        },
        "content": [
            {"type": "callout", "kind": "problema", "text": "Uso de **Entrar em *detached HEAD*:** com `.git`."},
        ],
    }

    out_pdf = tmp_path / "custom.pdf"
    res = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_pdf,
        custom_theme_typ=VALID_CUSTOM_THEME,
        fallback_to_default_theme=False,
    )

    assert out_pdf.exists() and out_pdf.stat().st_size > 0
    assert res.headers == {}
    # Garante que o theme.typ original no disco nao foi alterado
    assert default_theme_path.read_bytes() == original_default_bytes

    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_pdf), "-"], text=True)
        assert "CUSTOM-CALLOUT: PROBLEMA REAL" in txt
        assert "`" not in txt
        assert "**" not in txt
        assert "Entrar em detached HEAD:" in txt


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_broken_custom_theme_raises_422_error_or_falls_back_with_headers(tmp_path: Path):
    doc = {
        "metadata": {"book_title": "Teste Fallback", "author": "Almeida", "mode": "part"},
        "content": [{"type": "paragraph", "text": "Paragrafo simples."}],
    }

    # Sem fallback -> CustomThemeCompileError (mapeado para HTTP 422)
    with pytest.raises(CustomThemeCompileError) as exc_info:
        render_typst_detailed(
            "livro_tecnico_v2",
            doc,
            output_path=tmp_path / "fail.pdf",
            custom_theme_typ=BROKEN_SYNTAX_CUSTOM_THEME,
            fallback_to_default_theme=False,
        )
    assert exc_info.value.typst_stderr

    # Com fallback -> compila com theme.typ padrao + headers X-Theme-Fallback e X-Theme-Error
    out_fb = tmp_path / "fallback.pdf"
    res = render_typst_detailed(
        "livro_tecnico_v2",
        doc,
        output_path=out_fb,
        custom_theme_typ=BROKEN_SYNTAX_CUSTOM_THEME,
        fallback_to_default_theme=True,
    )
    assert out_fb.exists() and out_fb.stat().st_size > 0
    assert res.headers.get("X-Theme-Fallback") == "true"
    assert res.headers.get("X-Theme-Error")


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_render_rich_fixes_nested_markdown_and_backticks_in_all_fields(tmp_path: Path):
    doc = {
        "metadata": {
            "book_title": "Guia de `.git` e *Branching*",
            "subtitle": "Domine `git diff` e **fluxos *limpos***",
            "author": "Almeida",
            "mode": "book",
            "blurb": "Entenda `.git` sem mistérios.",
            "bullets": [
                "Use `git status` com frequência",
                "**Entrar em *detached HEAD*:** como sair sem perder commits",
            ],
        },
        "parts": [
            {
                "metadata": {
                    "chapter_number": 1,
                    "chapter_title": "Anatomia de `.git`",
                    "chapter_summary": "Explore `.git/HEAD` e `git log`.",
                    "learning_objectives": ["Inspecionar `.git/objects` com `git cat-file`"],
                    "part_number": 1,
                    "part_title": "Trabalhando com `git diff`",
                    "part_summary": "Compare **Working Tree** com `Staging Area`.",
                    "show_chapter_cover": True,
                },
                "content": [
                    {"type": "heading", "level": 1, "text": "1.1 Inspecionando `.git` no terminal"},
                    {
                        "type": "paragraph",
                        "text": "Atenção ao **Entrar em *detached HEAD*:** rode `git switch -c resgate` antes de mudar de branch.",
                    },
                    {
                        "type": "callout",
                        "kind": "erro_comum",
                        "title": "Ignorar `git diff --staged` antes do commit",
                        "text": "Sempre revise com `git diff` para evitar sujeira.",
                    },
                    {
                        "type": "checklist",
                        "title": "Checklist de `git commit` seguro",
                        "items": ["Verificou `git status`?", "Testou **antes de *empurrar***?"],
                    },
                ],
            }
        ],
    }

    out_pdf = tmp_path / "rich.pdf"
    res = render_typst_detailed("livro_tecnico_v2", doc, output_path=out_pdf)
    assert out_pdf.exists()
    assert res.warnings == []

    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_pdf), "-"], text=True)
        assert "`" not in txt, f"Crase literal encontrada no PDF:\n{txt}"
        assert "**" not in txt, f"Asterisco duplo literal encontrado no PDF:\n{txt}"
        assert "Entrar em detached HEAD:" in txt
        assert ".git" in txt
        assert "git diff --staged" in txt
        assert "git switch -c resgate" in txt


@pytest.mark.skipif(shutil.which("typst") is None, reason="typst CLI nao disponivel")
def test_code_disables_hyphenation_fits_80_cols_and_render_rich_preserves_spaces(tmp_path: Path):
    line_80 = "# " + "1234567890" * 7 + "12345678"  # exatos 80 caracteres
    assert len(line_80) == 80

    doc = {
        "metadata": {"book_title": "Teste Codigo e Espacos", "author": "Almeida", "mode": "part"},
        "content": [
            {
                "type": "paragraph",
                "text": "Use `git diff` para ver, rode `git add` `git commit` e **comando** `git status` *agora*.",
            },
            {
                "type": "code",
                "lang": "python",
                "content": f"{line_80}\nconfiguracao_extraordinariamente_desenvolvida = 'inconstitucionalissimamente'",
            },
        ],
    }

    out_pdf = tmp_path / "code_spaces.pdf"
    res = render_typst_detailed("livro_tecnico_v2", doc, output_path=out_pdf)
    assert out_pdf.exists()
    assert res.warnings == []

    if shutil.which("pdftotext"):
        txt = subprocess.check_output(["pdftotext", str(out_pdf), "-"], text=True)
        # Sem hifenizacao (soft hyphen) nem quebra de palavras em blocos de codigo
        assert "\u00ad" not in txt
        assert line_80 in txt
        assert "inconstitucionalissimamente" in txt
        # Espacos preservados antes e depois de inline code
        assert "Use git diff para ver" in txt
        assert "git add git commit" in txt
        assert "comando git status agora" in txt

