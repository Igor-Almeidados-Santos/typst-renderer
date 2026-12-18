"""Validacao estrutural, semantica e de sintaxe de codigo para documentos Typst."""

from __future__ import annotations

import ast
import json
import re
from typing import Any

HEX_COLOR_RE = re.compile(r"^#?([0-9A-Fa-f]{6})$")

SUPPORTED_MODES = {"cover", "toc", "part", "book"}
SUPPORTED_BLOCK_TYPES = {
    "heading",
    "paragraph",
    "list",
    "code",
    "table",
    "pagebreak",
    "callout",
    "image",
    "diagram",
    "quote",
    "checklist",
    "key_takeaways",
    "summary",
    "divider",
    # Atalhos semanticos convertidos para callout pelo renderer
    "tip",
    "dica",
    "warning",
    "aviso",
    "note",
    "nota",
    "error",
    "erro",
    "tradeoff",
    "trade_off",
}
CALLOUT_KIND_ALIASES = {
    "problema": "problema",
    "problem": "problema",
    "modelo_mental": "modelo_mental",
    "mental_model": "modelo_mental",
    "erro_comum": "erro_comum",
    "erro": "erro_comum",
    "error": "erro_comum",
    "armadilha": "erro_comum",
    "boa_pratica": "boa_pratica",
    "pratica": "boa_pratica",
    "best_practice": "boa_pratica",
    "dica": "dica",
    "tip": "dica",
    "checklist": "checklist",
    "estudo_de_caso": "estudo_de_caso",
    "case": "estudo_de_caso",
    "caso": "estudo_de_caso",
    "arquitetura": "arquitetura",
    "architecture": "arquitetura",
    "tradeoff": "tradeoff",
    "trade_off": "tradeoff",
    "trade-off": "tradeoff",
    "atencao": "atencao",
    "alerta": "atencao",
    "warning": "atencao",
    "aviso": "atencao",
    "conexao": "conexao",
    "next": "conexao",
    "nota": "nota",
    "note": "nota",
    "info": "nota",
}
PYTHON_LANGS = {"py", "python", "python3"}
JSON_LANGS = {"json"}


def extract_code_lang(block: dict[str, Any]) -> str:
    return str(
        block.get("lang")
        or block.get("language")
        or block.get("syntax")
        or "txt"
    ).strip()


def extract_code_content(block: dict[str, Any]) -> str:
    for key in ("content", "code", "text", "source"):
        val = block.get(key)
        if isinstance(val, str):
            return val
    lines = block.get("lines")
    if isinstance(lines, list):
        return "\n".join(str(line) for line in lines)
    return ""


def extract_table_columns(block: dict[str, Any]) -> list[Any]:
    for key in ("columns", "headers", "header", "cols"):
        val = block.get(key)
        if isinstance(val, list) and val:
            return val
    return []


def extract_table_rows(block: dict[str, Any], columns: list[Any] | None = None) -> list[list[Any]]:
    raw_rows: Any = None
    for key in ("rows", "data", "body"):
        val = block.get(key)
        if isinstance(val, list):
            raw_rows = val
            break
    if not isinstance(raw_rows, list):
        return []

    cols = columns or extract_table_columns(block)
    normalized: list[list[Any]] = []
    for row in raw_rows:
        if isinstance(row, list):
            normalized.append(row)
        elif isinstance(row, dict) and cols:
            normalized.append([row.get(str(c), "") for c in cols])
        elif isinstance(row, dict):
            normalized.append(list(row.values()))
        else:
            normalized.append([row])
    return normalized


def _parse_rgb(value: Any) -> tuple[int, int, int] | None:
    if isinstance(value, (list, tuple)) and len(value) == 3:
        try:
            r, g, b = int(value[0]), int(value[1]), int(value[2])
            if 0 <= r <= 255 and 0 <= g <= 255 and 0 <= b <= 255:
                return (r, g, b)
        except (TypeError, ValueError):
            return None
    if isinstance(value, str):
        match = HEX_COLOR_RE.match(value.strip())
        if match:
            h = match.group(1)
            return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))
    return None


def _relative_luminance(rgb: tuple[int, int, int]) -> float:
    def _channel(c: int) -> float:
        s = c / 255.0
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    r, g, b = rgb
    return 0.2126 * _channel(r) + 0.7152 * _channel(g) + 0.0722 * _channel(b)


def contrast_ratio(fg: tuple[int, int, int], bg: tuple[int, int, int]) -> float:
    l1 = _relative_luminance(fg)
    l2 = _relative_luminance(bg)
    lighter, darker = max(l1, l2), min(l1, l2)
    return (lighter + 0.05) / (darker + 0.05)


def validate_python_code(source: str) -> str | None:
    """Valida sintaxe Python com `ast.parse`. Retorna mensagem de erro ou None se valido."""
    cleaned = (source or "").strip()
    if not cleaned:
        return None
    try:
        ast.parse(source)
        return None
    except SyntaxError as exc:
        line_info = f"linha {exc.lineno}" if exc.lineno else "linha desconhecida"
        return f"Erro de sintaxe Python ({line_info}): {exc.msg}"


def validate_json_code(source: str) -> str | None:
    """Valida sintaxe JSON com `json.loads`. Retorna mensagem de erro ou None se valido."""
    cleaned = (source or "").strip()
    if not cleaned:
        return None
    try:
        json.loads(source)
        return None
    except json.JSONDecodeError as exc:
        return f"Erro de sintaxe JSON (linha {exc.lineno}, col {exc.colno}): {exc.msg}"


def _validate_blocks(blocks: list[Any], prefix: str = "") -> list[str]:
    warnings: list[str] = []

    for i, block in enumerate(blocks):
        loc = f"{prefix}content[{i}]"
        if not isinstance(block, dict):
            warnings.append(f"{loc} invalido (esperado objeto JSON)")
            continue

        block_type = str(block.get("type", "")).strip().lower()
        if not block_type:
            warnings.append(f"{loc} sem campo 'type'")
            continue

        if block_type not in SUPPORTED_BLOCK_TYPES:
            warnings.append(f"{loc} possui tipo desconhecido '{block_type}'")
            continue

        if block_type == "table":
            cols = extract_table_columns(block)
            rows = extract_table_rows(block, cols)
            if not cols:
                warnings.append(f"table[{i}] sem columns")
            else:
                for r_idx, row in enumerate(rows):
                    if len(row) != len(cols):
                        warnings.append(
                            f"table[{i}] row[{r_idx}] tem {len(row)} colunas, esperado {len(cols)}"
                        )

        elif block_type == "code":
            lang = extract_code_lang(block).lower()
            content = extract_code_content(block)
            skip_check = bool(block.get("skip_syntax_check", False))
            if not skip_check and content.strip():
                if lang in PYTHON_LANGS:
                    err = validate_python_code(content)
                    if err:
                        warnings.append(f"{loc} (code/python): {err}")
                elif lang in JSON_LANGS:
                    err = validate_json_code(content)
                    if err:
                        warnings.append(f"{loc} (code/json): {err}")

        elif block_type == "callout":
            raw_kind = str(
                block.get("kind") or block.get("callout_type") or block.get("variant") or "nota"
            ).strip().lower()
            if raw_kind not in CALLOUT_KIND_ALIASES:
                warnings.append(
                    f"{loc} (callout): tipo '{raw_kind}' nao reconhecido; usando estilo padrao 'nota'"
                )
            has_body = bool(
                block.get("text")
                or block.get("body")
                or block.get("content")
                or block.get("items")
                or block.get("paragraphs")
            )
            if not has_body:
                warnings.append(f"{loc} (callout): sem 'text', 'paragraphs' ou 'items'")

        elif block_type in {"image", "diagram"}:
            has_source = any(
                block.get(k)
                for k in (
                    "path",
                    "image_path",
                    "src",
                    "base64",
                    "image_base64",
                    "url",
                    "image_url",
                    "svg",
                    # Diagramas ASCII enviados com code/content/text/lines tambem sao suportados
                    "code",
                    "content",
                    "text",
                    "lines",
                )
            )
            if not has_source:
                warnings.append(f"{loc} ({block_type}): sem fonte de imagem (path, svg, base64, url ou diagram text)")

        elif block_type in {"checklist", "key_takeaways", "summary"}:
            if not block.get("items") and not block.get("text") and not block.get("body"):
                warnings.append(f"{loc} ({block_type}): sem 'items' ou 'text'")

    return warnings


def validate_document(doc: dict[str, Any]) -> list[str]:
    """Valida a estrutura do documento e retorna lista de warnings nao bloqueantes."""
    warnings: list[str] = []

    if not isinstance(doc, dict):
        return ["documento invalido (nao e objeto JSON)"]

    metadata = doc.get("metadata", {})
    content = doc.get("content", [])

    if not isinstance(metadata, dict):
        warnings.append("metadata inválido (não é objeto)")
        return warnings

    if not metadata.get("title") and not metadata.get("book_title"):
        warnings.append("metadata.title e metadata.book_title ausentes (um deles é recomendado)")
    if not metadata.get("author"):
        warnings.append("metadata.author ausente")

    mode = str(metadata.get("mode", "part")).strip().lower()
    if mode not in SUPPORTED_MODES:
        warnings.append(f"metadata.mode '{mode}' desconhecido (suportados: {', '.join(sorted(SUPPORTED_MODES))})")

    # Aviso de contraste editorial (WCAG AA minimo 4.5:1 para texto normal)
    body_rgb = _parse_rgb(metadata.get("color_body") or metadata.get("brand_ink"))
    paper_rgb = _parse_rgb(metadata.get("brand_paper"))
    if body_rgb and paper_rgb:
        ratio = contrast_ratio(body_rgb, paper_rgb)
        if ratio < 4.5:
            warnings.append(
                f"Contraste baixo entre texto do corpo e fundo da pagina ({ratio:.2f}:1; recomendado >= 4.5:1)"
            )

    code_fg = _parse_rgb(metadata.get("color_code_text"))
    code_bg = _parse_rgb(metadata.get("color_code_bg"))
    if code_fg and code_bg:
        ratio = contrast_ratio(code_fg, code_bg)
        if ratio < 4.5:
            warnings.append(
                f"Contraste baixo no bloco de codigo ({ratio:.2f}:1; recomendado >= 4.5:1)"
            )

    if mode == "book":
        parts = doc.get("parts")
        if not isinstance(parts, list) or not parts:
            warnings.append("mode='book' sem lista valida em 'parts'")
        else:
            for p_idx, part in enumerate(parts):
                if not isinstance(part, dict):
                    warnings.append(f"parts[{p_idx}] invalido (esperado objeto)")
                    continue
                p_content = part.get("content", [])
                if not isinstance(p_content, list):
                    warnings.append(f"parts[{p_idx}].content invalido (nao e lista)")
                else:
                    warnings.extend(_validate_blocks(p_content, prefix=f"parts[{p_idx}]."))
    else:
        if not isinstance(content, list):
            warnings.append("content inválido (não é lista)")
        else:
            warnings.extend(_validate_blocks(content))

    return warnings


def cover_usage_warnings(template_id: str, doc: dict[str, Any]) -> list[str]:
    metadata = doc.get("metadata", {}) if isinstance(doc, dict) else {}
    if not isinstance(metadata, dict):
        return []

    has_cover_image = bool(
        metadata.get("cover_image_base64")
        or metadata.get("cover_image_url")
        or metadata.get("cover_image_path")
    )
    if not has_cover_image:
        return []

    mode = str(metadata.get("mode", "part")).strip().lower()
    include_cover = bool(metadata.get("include_cover", False))
    if template_id == "livro_tecnico_v2" and mode not in {"cover", "book"} and not include_cover:
        return ["Imagem de capa enviada, mas metadata.mode nao e 'cover' nem 'book'; a imagem nao aparecera nesta renderizacao."]

    return []
