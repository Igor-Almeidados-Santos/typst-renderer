from __future__ import annotations

from app.validator import (
    contrast_ratio,
    cover_usage_warnings,
    validate_document,
    validate_json_code,
    validate_python_code,
)


def test_validate_python_code_valid_and_invalid():
    assert validate_python_code("def soma(a: int, b: int) -> int:\n    return a + b\n") is None
    err = validate_python_code("def quebrado(:\n    pass")
    assert err is not None
    assert "Erro de sintaxe Python" in err
    assert "linha 1" in err


def test_validate_json_code_valid_and_invalid():
    assert validate_json_code('{"ok": true, "items": [1, 2]}') is None
    err = validate_json_code('{"ok": true,}')
    assert err is not None
    assert "Erro de sintaxe JSON" in err


def test_validate_document_checks_python_ast_in_code_blocks():
    doc = {
        "metadata": {"book_title": "Livro Python", "author": "Almeida", "mode": "part"},
        "content": [
            {"type": "code", "lang": "python", "content": "x = 1 + 2\nprint(x)"},
            {"type": "code", "lang": "python", "content": "if True print('erro')"},
            {
                "type": "code",
                "lang": "python",
                "skip_syntax_check": True,
                "content": "if True print('ignorado propositalmente')",
            },
        ],
    }
    warnings = validate_document(doc)
    assert len(warnings) == 1
    assert "content[1] (code/python)" in warnings[0]
    assert "Erro de sintaxe Python" in warnings[0]


def test_validate_document_checks_callouts_diagrams_tables_and_contrast():
    doc = {
        "metadata": {
            "book_title": "Teste Editorial",
            "author": "Almeida",
            "mode": "part",
            "color_body": "#E2E8F0",
            "brand_paper": "#FFFFFF",
        },
        "content": [
            {"type": "callout", "kind": "inexistente"},
            {"type": "diagram", "caption": "Sem fonte"},
            {"type": "table", "columns": ["A", "B"], "rows": [["so-uma"]]},
        ],
    }
    warnings = validate_document(doc)
    joined = "\n".join(warnings)
    assert "Contraste baixo" in joined
    assert "callout" in joined
    assert "diagram" in joined
    assert "tem 1 colunas, esperado 2" in joined


def test_contrast_ratio_black_on_white():
    ratio = contrast_ratio((0, 0, 0), (255, 255, 255))
    assert ratio > 20.9


def test_cover_usage_warnings_allows_cover_and_book_modes():
    doc_part = {"metadata": {"mode": "part", "cover_image_path": "cover.png"}}
    doc_cover = {"metadata": {"mode": "cover", "cover_image_path": "cover.png"}}
    doc_book = {"metadata": {"mode": "book", "cover_image_path": "cover.png"}}

    assert len(cover_usage_warnings("livro_tecnico_v2", doc_part)) == 1
    assert cover_usage_warnings("livro_tecnico_v2", doc_cover) == []
    assert cover_usage_warnings("livro_tecnico_v2", doc_book) == []
