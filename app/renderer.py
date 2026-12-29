from __future__ import annotations

import base64
import copy
import json
import os
import re
import shutil
import subprocess
import time
import unicodedata
import uuid
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any
from urllib.request import Request, urlopen

from app.config import get_settings
from app.security import (
    CustomThemeCompileError,
    ThemeValidationError,
    UnsafeURLError,
    validate_custom_theme,
    validate_external_url,
)
from app.validator import (
    CALLOUT_KIND_ALIASES,
    cover_usage_warnings,
    extract_code_content,
    extract_code_lang,
    extract_table_columns,
    extract_table_rows,
    validate_document,
)

BASE_DIR = Path(__file__).resolve().parent.parent
TEMPLATES_DIR = BASE_DIR / "templates"
FONTS_DIR = TEMPLATES_DIR / "fonts"
JOBS_DIR = BASE_DIR / "jobs"
STORAGE_DIR = BASE_DIR / "storage"
SUPPORTED_TEMPLATE_ID = "livro_tecnico_v2"
THEMES_DIR = TEMPLATES_DIR / SUPPORTED_TEMPLATE_ID / "themes"
THEME_ID_RE = re.compile(r"^[a-z0-9][a-z0-9_]{0,63}$")
MAX_ERROR_TEXT_CHARS = 4000
HEX_COLOR_RE = re.compile(r"^#?([0-9A-Fa-f]{6})$")

SUPPORTED_PAPER_SIZES = {"a4", "a5", "letter", "6x9", "trade", "royal"}

PYTHON_KEYWORDS = {
    "and", "as", "assert", "async", "await", "break", "class", "continue", "def", "del",
    "elif", "else", "except", "False", "finally", "for", "from", "global", "if", "import",
    "in", "is", "lambda", "None", "nonlocal", "not", "or", "pass", "raise", "return",
    "True", "try", "while", "with", "yield", "match", "case",
}
JS_KEYWORDS = {
    "break", "case", "catch", "class", "const", "continue", "debugger", "default", "delete",
    "do", "else", "export", "extends", "false", "finally", "for", "function", "if", "import",
    "in", "instanceof", "let", "new", "null", "return", "super", "switch", "this", "throw",
    "true", "try", "typeof", "var", "void", "while", "with", "yield", "await", "async",
    "interface", "type", "enum", "implements", "readonly", "private", "public", "protected",
    "from", "as", "undefined",
}
SQL_KEYWORDS = {
    "SELECT", "FROM", "WHERE", "INSERT", "INTO", "VALUES", "UPDATE", "SET", "DELETE",
    "CREATE", "TABLE", "INDEX", "VIEW", "ALTER", "DROP", "JOIN", "INNER", "LEFT", "RIGHT",
    "FULL", "OUTER", "ON", "GROUP", "BY", "ORDER", "ASC", "DESC", "HAVING", "LIMIT",
    "OFFSET", "AS", "AND", "OR", "NOT", "NULL", "IS", "IN", "EXISTS", "BETWEEN", "LIKE",
    "DISTINCT", "PRIMARY", "KEY", "FOREIGN", "REFERENCES", "UNIQUE", "DEFAULT", "CHECK",
    "CONSTRAINT", "BEGIN", "COMMIT", "ROLLBACK", "TRANSACTION", "WITH", "UNION", "ALL",
    "CASE", "WHEN", "THEN", "ELSE", "END", "EXPLAIN", "ANALYZE", "RETURNING",
}
BASH_KEYWORDS = {
    "if", "then", "else", "elif", "fi", "for", "in", "do", "done", "while", "until",
    "case", "esac", "function", "return", "exit", "export", "local", "readonly", "set",
    "unset", "shift", "source", "echo", "cd", "pwd", "sudo", "docker", "git", "curl",
    "python", "python3", "uvicorn", "pytest", "typst",
}
DOCKER_KEYWORDS = {
    "FROM", "RUN", "CMD", "LABEL", "EXPOSE", "ENV", "ADD", "COPY", "ENTRYPOINT",
    "VOLUME", "USER", "WORKDIR", "ARG", "ONBUILD", "STOPSIGNAL", "HEALTHCHECK", "SHELL", "AS",
}
GO_KEYWORDS = {
    "break", "case", "chan", "const", "continue", "default", "defer", "else", "fallthrough",
    "for", "func", "go", "goto", "if", "import", "interface", "map", "package", "range",
    "return", "select", "struct", "switch", "type", "var", "true", "false", "nil",
}
RUST_KEYWORDS = {
    "as", "async", "await", "break", "const", "continue", "crate", "dyn", "else", "enum",
    "extern", "false", "fn", "for", "if", "impl", "in", "let", "loop", "match", "mod",
    "move", "mut", "pub", "ref", "return", "self", "Self", "static", "struct", "super",
    "trait", "true", "type", "unsafe", "use", "where", "while",
}

INLINE_TOKEN_RE = re.compile(
    r"""
    (?P<code>`[^`\n]+`)
    |(?P<bold_italic>\*\*\*[^*\n]+?\*\*\*)
    |(?P<bold>\*\*[^*\n]+?\*\*)
    |(?P<italic>(?<!\*)\*[^*\n]+?\*(?!\*))
    """,
    re.VERBOSE,
)


def parse_inline_runs(text: Any) -> list[dict[str, str]]:
    """Converte markdown inline simples (`**negrito**`, `*italico*`, `` `code` ``) em runs estruturados."""
    raw = text if isinstance(text, str) else str(text or "")
    if not raw:
        return [{"kind": "text", "text": ""}]

    runs: list[dict[str, str]] = []
    cursor = 0
    for match in INLINE_TOKEN_RE.finditer(raw):
        start, end = match.span()
        if start > cursor:
            runs.append({"kind": "text", "text": raw[cursor:start]})

        kind = match.lastgroup or "text"
        token = match.group(0)
        if kind == "code":
            inner = token[1:-1]
        elif kind == "bold_italic":
            inner = token[3:-3]
        elif kind == "bold":
            inner = token[2:-2]
        elif kind == "italic":
            inner = token[1:-1]
        else:
            inner = token

        if inner:
            runs.append({"kind": kind, "text": inner})
        cursor = end

    if cursor < len(raw):
        runs.append({"kind": "text", "text": raw[cursor:]})

    return runs or [{"kind": "text", "text": raw}]


def _lang_family(lang: Any) -> str:
    value = str(lang or "").strip().lower()
    if value in {"py", "python", "python3"}:
        return "python"
    if value in {"js", "javascript", "node", "nodejs", "ts", "typescript", "tsx", "jsx"}:
        return "javascript"
    if value in {"sql", "postgres", "postgresql", "sqlite", "mysql"}:
        return "sql"
    if value in {"sh", "bash", "zsh", "shell", "console", "terminal", "powershell", "ps1"}:
        return "bash"
    if value in {"dockerfile", "docker"}:
        return "dockerfile"
    if value in {"yaml", "yml"}:
        return "yaml"
    if value in {"json", "jsonc"}:
        return "json"
    if value in {"go", "golang"}:
        return "go"
    if value in {"rs", "rust"}:
        return "rust"
    return "generic"


def _token_regex_for_lang(lang_family: str) -> re.Pattern[str]:
    if lang_family == "python":
        keywords = "|".join(sorted(re.escape(k) for k in PYTHON_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>\"\"\"[\s\S]*?\"\"\"|'''[\s\S]*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
            |(?P<comment>\#.*$)
            |(?P<decorator>@[A-Za-z_][A-Za-z0-9_.]*)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<function>\b[A-Za-z_][A-Za-z0-9_]*(?=\s*\())
            |(?P<operator>[+\-*/%=<>!&|^~?:]+)
            """,
            re.VERBOSE,
        )

    if lang_family == "javascript":
        keywords = "|".join(sorted(re.escape(k) for k in JS_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`)
            |(?P<comment>//.*$)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<function>\b[A-Za-z_$][A-Za-z0-9_$]*(?=\s*\())
            |(?P<operator>[+\-*/%=<>!&|^~?:]+)
            """,
            re.VERBOSE,
        )

    if lang_family == "sql":
        keywords = "|".join(sorted(re.escape(k) for k in SQL_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>'(?:''|[^'])*'|"(?:""|[^"])*")
            |(?P<comment>--.*$)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<function>\b[A-Za-z_][A-Za-z0-9_]*(?=\s*\())
            |(?P<operator>[+\-*/%=<>!|]+)
            """,
            re.VERBOSE | re.IGNORECASE,
        )

    if lang_family == "bash":
        keywords = "|".join(sorted(re.escape(k) for k in BASH_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>"(?:\\.|[^"\\])*"|'[^']*')
            |(?P<comment>\#.*$)
            |(?P<decorator>\$[A-Za-z_][A-Za-z0-9_]*|\$\{{[^}}]+\}})
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<operator>[|&;<>=-]+)
            """,
            re.VERBOSE,
        )

    if lang_family == "dockerfile":
        keywords = "|".join(sorted(re.escape(k) for k in DOCKER_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>"(?:\\.|[^"\\])*"|'[^']*')
            |(?P<comment>\#.*$)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<decorator>\$[A-Za-z_][A-Za-z0-9_]*|\$\{{[^}}]+\}})
            |(?P<number>\b\d+(?:\.\d+)?\b)
            """,
            re.VERBOSE,
        )

    if lang_family == "json":
        return re.compile(
            r"""
            (?P<function>"(?:\\.|[^"\\])*"(?=\s*:))
            |(?P<string>"(?:\\.|[^"\\])*")
            |(?P<keyword>\b(?:true|false|null)\b)
            |(?P<number>-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)
            """,
            re.VERBOSE,
        )

    if lang_family == "yaml":
        return re.compile(
            r"""
            (?P<comment>\#.*$)
            |(?P<function>^[ \t-]*[A-Za-z0-9_.-]+(?=\s*:))
            |(?P<string>"(?:\\.|[^"\\])*"|'[^']*')
            |(?P<keyword>\b(?:true|false|null|yes|no)\b)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            """,
            re.VERBOSE,
        )

    if lang_family == "go":
        keywords = "|".join(sorted(re.escape(k) for k in GO_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>"(?:\\.|[^"\\])*"|`[^`]*`)
            |(?P<comment>//.*$)
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<function>\b[A-Za-z_][A-Za-z0-9_]*(?=\s*\())
            |(?P<operator>[:+\-*/%=<>!&|^]+)
            """,
            re.VERBOSE,
        )

    if lang_family == "rust":
        keywords = "|".join(sorted(re.escape(k) for k in RUST_KEYWORDS))
        return re.compile(
            rf"""
            (?P<string>"(?:\\.|[^"\\])*")
            |(?P<comment>//.*$)
            |(?P<decorator>\#\[[^\]]+\])
            |(?P<number>\b\d+(?:\.\d+)?\b)
            |(?P<keyword>\b(?:{keywords})\b)
            |(?P<function>\b[A-Za-z_][A-Za-z0-9_]*!?(?=\s*\())
            |(?P<operator>[+\-*/%=<>!&|^?:]+)
            """,
            re.VERBOSE,
        )

    return re.compile(
        r"""
        (?P<string>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`)
        |(?P<comment>(//.*$)|(\#.*$))
        |(?P<number>\b\d+(?:\.\d+)?\b)
        |(?P<function>\b[A-Za-z_][A-Za-z0-9_]*(?=\s*\())
        |(?P<operator>[+\-*/%=<>!&|^~?:]+)
        """,
        re.VERBOSE,
    )


def _build_code_segments(lang: Any, content: Any) -> list[list[dict[str, str]]]:
    text = content if isinstance(content, str) else str(content or "")
    lang_family = _lang_family(lang)
    pattern = _token_regex_for_lang(lang_family)

    output: list[list[dict[str, str]]] = []
    for line in text.split("\n"):
        line_segments: list[dict[str, str]] = []
        cursor = 0
        for match in pattern.finditer(line):
            start, end = match.span()
            if start > cursor:
                plain = line[cursor:start]
                if plain:
                    line_segments.append({"kind": "plain", "text": plain})

            kind = match.lastgroup or "plain"
            token_text = match.group(0)
            if token_text:
                line_segments.append({"kind": kind, "text": token_text})
            cursor = end

        if cursor < len(line):
            tail = line[cursor:]
            if tail:
                line_segments.append({"kind": "plain", "text": tail})

        if not line_segments:
            line_segments.append({"kind": "plain", "text": ""})
        output.append(line_segments)

    return output


def _clip_error_text(value: str, limit: int = MAX_ERROR_TEXT_CHARS) -> str:
    if len(value) <= limit:
        return value
    return value[:limit] + f"\n... (truncado, total={len(value)} chars)"


def _int_or_none(value: Any) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, float) and value.is_integer():
        return int(value)
    if isinstance(value, str):
        raw = value.strip()
        if raw.isdigit():
            return int(raw)
    return None


def _safe_pdf_filename_part(value: Any, fallback: str) -> str:
    if not isinstance(value, str):
        value = str(value or "")
    raw = unicodedata.normalize("NFKD", value)
    raw = "".join(ch for ch in raw if not unicodedata.combining(ch))
    raw = re.sub(r'[<>:"/\\|?*]', " ", raw)
    raw = re.sub(r"\s+", " ", raw).strip()
    raw = raw.rstrip(". ")
    return raw if raw else fallback


def _build_pdf_filename(document: dict[str, Any], job_id: str) -> str:
    metadata = document.get("metadata", {}) if isinstance(document, dict) else {}
    if not isinstance(metadata, dict):
        return f"{job_id}.pdf"

    book_title = _safe_pdf_filename_part(
        metadata.get("book_title") or metadata.get("title") or "Livro",
        "Livro",
    )
    mode = str(metadata.get("mode", "part")).strip().lower()

    if mode == "book":
        return f"{book_title} - Livro Completo.pdf"
    if mode == "cover":
        return f"{book_title} - Capa.pdf"
    if mode == "toc":
        return f"{book_title} - Sumario.pdf"

    chapter_number = _int_or_none(metadata.get("chapter_number"))
    part_number = _int_or_none(metadata.get("part_number"))

    if chapter_number is None:
        chapter_number = 0
    if part_number is None:
        part_number = 0

    return f"{book_title} - Capitulo {chapter_number:02d} - Parte {part_number}.pdf"


def _external_fetch_headers() -> dict[str, str]:
    return {
        "User-Agent": "typst-renderer/2.0",
    }


def ensure_dirs() -> None:
    JOBS_DIR.mkdir(parents=True, exist_ok=True)
    STORAGE_DIR.mkdir(parents=True, exist_ok=True)


def list_templates() -> list[str]:
    if not TEMPLATES_DIR.exists():
        return []

    only = TEMPLATES_DIR / SUPPORTED_TEMPLATE_ID
    return [SUPPORTED_TEMPLATE_ID] if only.exists() and only.is_dir() else []


def list_themes() -> list[str]:
    """Retorna os identificadores de temas embutidos em templates/livro_tecnico_v2/themes/."""
    if not THEMES_DIR.exists() or not THEMES_DIR.is_dir():
        return []
    return sorted(
        p.stem
        for p in THEMES_DIR.iterdir()
        if p.is_file() and p.suffix.lower() == ".typ" and THEME_ID_RE.match(p.stem)
    )


def resolve_theme_file(theme_id: str) -> Path:
    """Valida e resolve `<theme_id>.typ` dentro de `THEMES_DIR` sem risco de path traversal."""
    cleaned = (theme_id or "").strip()
    if not THEME_ID_RE.match(cleaned):
        raise ThemeValidationError(
            f"theme_id invalido: '{theme_id}'. Use apenas letras minusculas, digitos e underscore."
        )
    candidate = (THEMES_DIR / f"{cleaned}.typ").resolve()
    if candidate.parent != THEMES_DIR.resolve() or not candidate.exists() or not candidate.is_file():
        available = ", ".join(list_themes()) or "nenhum"
        raise ThemeValidationError(
            f"theme_id '{cleaned}' nao encontrado. Temas disponiveis: {available}."
        )
    return candidate


def _extension_from_content_type(content_type: str | None) -> str | None:
    if not content_type:
        return None

    value = content_type.lower()
    if "svg" in value:
        return ".svg"
    if "jpeg" in value or "jpg" in value:
        return ".jpg"
    if "png" in value:
        return ".png"
    if "webp" in value:
        return ".webp"
    return None


def _extension_from_image_bytes(data: bytes) -> str | None:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    if data.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return ".webp"
    stripped = data.lstrip()[:200].lower()
    if stripped.startswith(b"<svg") or (stripped.startswith(b"<?xml") and b"<svg" in stripped):
        return ".svg"
    return None


def _pick_image_extension(data: bytes, content_type: str | None = None) -> str:
    return _extension_from_content_type(content_type) or _extension_from_image_bytes(data) or ".png"


def _bundled_font_stems() -> set[str]:
    if not FONTS_DIR.exists():
        return set()
    stems: set[str] = set()
    for p in FONTS_DIR.iterdir():
        if p.is_file() and p.suffix.lower() in {".ttf", ".otf"}:
            stems.add(p.stem.lower())
    return stems


def _has_bundled_font(alias_lower: str, stems: set[str]) -> bool:
    compact = re.sub(r"[\s_-]+", "", alias_lower)
    return any(re.sub(r"[\s_-]+", "", s).startswith(compact) for s in stems)


def _normalize_font_family(name: Any, role: str = "body") -> str:
    """Resolve fontes para familias editoriais reais empacotadas em `templates/fonts/`.

    Preserva a separacao tipografica entre:
      - `title` / `heading` -> IBM Plex Sans
      - `body` -> IBM Plex Serif
      - `mono` -> IBM Plex Mono
    Se o usuario empacotar outra fonte em `templates/fonts/` (ex.: Inter ou JetBrains Mono),
    o nome original e preservado automaticamente.
    """
    role_defaults = {
        "title": "IBM Plex Sans",
        "heading": "IBM Plex Sans",
        "body": "IBM Plex Serif",
        "mono": "IBM Plex Mono",
    }
    fallback = role_defaults.get(role, "IBM Plex Serif")

    if not isinstance(name, str) or not name.strip():
        return fallback

    value = name.strip()
    alias = value.casefold()
    stems = _bundled_font_stems()

    if _has_bundled_font(alias, stems):
        return value

    sans_aliases = {
        "inter",
        "montserrat",
        "poppins",
        "roboto",
        "open sans",
        "source sans 3",
        "source sans pro",
        "ibm plex sans",
        "space grotesk",
        "aptos",
        "arial",
        "helvetica",
        "noto sans",
        "lato",
        "nunito",
        "work sans",
        "fira sans",
        "exo",
        "exo 2",
        "dm sans",
    }
    serif_aliases = {
        "source serif 4",
        "source serif pro",
        "ibm plex serif",
        "merriweather",
        "georgia",
        "times new roman",
        "noto serif",
        "pt serif",
        "liberation serif",
        "libertinus serif",
        "new computer modern",
    }
    mono_aliases = {
        "jetbrains mono",
        "fira code",
        "cascadia code",
        "consolas",
        "source code pro",
        "ibm plex mono",
        "courier new",
        "noto sans mono",
        "liberation mono",
        "dm mono",
        "hack",
    }

    if role == "mono" or alias in mono_aliases:
        return "IBM Plex Mono"
    if alias in sans_aliases:
        return "IBM Plex Sans"
    if alias in serif_aliases:
        return "IBM Plex Serif"

    return value


def _normalize_visual_metadata(doc: dict[str, Any]) -> None:
    metadata = doc.get("metadata", {})
    if not isinstance(metadata, dict):
        return

    metadata["font_title"] = _normalize_font_family(metadata.get("font_title"), role="title")
    metadata["font_heading"] = _normalize_font_family(
        metadata.get("font_heading", metadata.get("font_title")),
        role="heading",
    )
    metadata["font_body"] = _normalize_font_family(metadata.get("font_body"), role="body")
    metadata["font_mono"] = _normalize_font_family(metadata.get("font_mono"), role="mono")

    doc["metadata"] = metadata


def _hex_to_rgb_triplet(value: Any) -> Any:
    if not isinstance(value, str):
        return value
    match = HEX_COLOR_RE.match(value.strip())
    if not match:
        return value

    hex_part = match.group(1)
    return [
        int(hex_part[0:2], 16),
        int(hex_part[2:4], 16),
        int(hex_part[4:6], 16),
    ]


def _normalize_color_block_list(blocks: list[Any]) -> None:
    for block in blocks:
        if not isinstance(block, dict):
            continue
        if block.get("type") != "code":
            continue

        for theme_key in ["theme", "tema"]:
            theme_obj = block.get(theme_key)
            if not isinstance(theme_obj, dict):
                continue
            for color_key in [
                "bg",
                "border",
                "header_bg",
                "header_text",
                "text",
                "line_number",
                "keyword",
                "string",
                "comment",
                "number",
                "function",
                "operator",
                "decorator",
                "plain",
            ]:
                if color_key in theme_obj:
                    theme_obj[color_key] = _hex_to_rgb_triplet(theme_obj.get(color_key))


def _normalize_color_payload(doc: dict[str, Any]) -> None:
    metadata = doc.get("metadata", {})
    if isinstance(metadata, dict):
        metadata_color_keys = [
            "brand_primary",
            "brand_secondary",
            "brand_accent",
            "brand_ink",
            "brand_muted",
            "brand_line",
            "brand_tint",
            "brand_paper",
            "color_body",
            "color_heading",
            "color_heading_muted",
            "color_heading_rule",
            "color_code_bg",
            "color_code_text",
            "color_code_border",
            "color_code_header_bg",
            "color_code_header_text",
            "color_table_header_bg",
            "color_table_header_text",
            "color_table_body_bg",
            "color_table_body_text",
        ]
        for key in metadata_color_keys:
            if key in metadata:
                metadata[key] = _hex_to_rgb_triplet(metadata.get(key))
        doc["metadata"] = metadata

    content = doc.get("content")
    if isinstance(content, list):
        _normalize_color_block_list(content)

    parts = doc.get("parts")
    if isinstance(parts, list):
        for part in parts:
            if isinstance(part, dict) and isinstance(part.get("content"), list):
                _normalize_color_block_list(part["content"])


SHORTHAND_CALLOUT_TYPES = {
    "tip": "dica",
    "dica": "dica",
    "warning": "atencao",
    "aviso": "atencao",
    "note": "nota",
    "nota": "nota",
    "error": "erro_comum",
    "erro": "erro_comum",
    "tradeoff": "tradeoff",
    "trade_off": "tradeoff",
}


def _normalize_block_list(blocks: list[Any]) -> None:
    for block in blocks:
        if not isinstance(block, dict):
            continue
        block_type = str(block.get("type", "")).strip().lower()

        if block_type in SHORTHAND_CALLOUT_TYPES:
            block["type"] = "callout"
            block["kind"] = SHORTHAND_CALLOUT_TYPES[block_type]
            block_type = "callout"

        if block_type == "heading":
            heading_text = block.get("text") or block.get("title") or block.get("content") or ""
            block["text"] = str(heading_text)

        elif block_type == "code":
            lang = extract_code_lang(block)
            code_body = extract_code_content(block)
            block["lang"] = lang
            block["content"] = code_body
            if not block.get("title") and (block.get("filename") or block.get("label")):
                block["title"] = block.get("filename") or block.get("label")
            if isinstance(block.get("theme"), str):
                block.pop("theme", None)
            if isinstance(block.get("tema"), str):
                block.pop("tema", None)
            if "theme" not in block and "tema" in block:
                block["theme"] = block.get("tema")
            if "segments" not in block:
                block["segments"] = _build_code_segments(lang, code_body)

        elif block_type == "paragraph":
            para_text = block.get("text") or block.get("body") or block.get("content") or ""
            block["text"] = str(para_text)
            if "runs" not in block:
                block["runs"] = parse_inline_runs(block["text"])

        elif block_type in {"list", "checklist", "key_takeaways", "summary"}:
            items = block.get("items")
            if isinstance(items, list) and "item_runs" not in block:
                parsed_items: list[Any] = []
                for item in items:
                    if isinstance(item, dict):
                        title_str = str(item.get("title", "")).strip()
                        text_str = str(item.get("text") or item.get("body") or "").strip()
                        combined = f"**{title_str}:** {text_str}" if title_str and text_str else (title_str or text_str)
                        parsed_items.append(parse_inline_runs(combined))
                    else:
                        parsed_items.append(parse_inline_runs(item))
                block["item_runs"] = parsed_items
            raw_text = block.get("text") or block.get("body")
            if raw_text and "runs" not in block:
                block["text"] = str(raw_text)
                block["runs"] = parse_inline_runs(block["text"])

        elif block_type == "callout":
            raw_kind = str(
                block.get("kind") or block.get("callout_type") or block.get("variant") or "nota"
            ).strip().lower()
            block["kind"] = CALLOUT_KIND_ALIASES.get(raw_kind, "nota")
            raw_text = block.get("text") or block.get("body") or block.get("content")
            if raw_text and "runs" not in block:
                block["text"] = str(raw_text)
                block["runs"] = parse_inline_runs(block["text"])
            paragraphs = block.get("paragraphs")
            if isinstance(paragraphs, list) and "paragraph_runs" not in block:
                block["paragraph_runs"] = [parse_inline_runs(p) for p in paragraphs]
            items = block.get("items")
            if isinstance(items, list) and "item_runs" not in block:
                block["item_runs"] = [parse_inline_runs(it) for it in items]

        elif block_type == "quote":
            raw_text = block.get("text") or block.get("body") or block.get("content") or ""
            block["text"] = str(raw_text)
            if block["text"] and "runs" not in block:
                block["runs"] = parse_inline_runs(block["text"])

        elif block_type == "table":
            cols = extract_table_columns(block)
            rows = extract_table_rows(block, cols)
            block["columns"] = cols
            block["rows"] = rows
            if cols and "column_runs" not in block:
                block["column_runs"] = [parse_inline_runs(c) for c in cols]
            if rows and "row_runs" not in block:
                block["row_runs"] = [
                    [parse_inline_runs(cell) for cell in row]
                    for row in rows
                ]

        elif block_type in {"image", "diagram"}:
            if not block.get("title") and block.get("label"):
                block["title"] = block.get("label")
            ascii_body = extract_code_content(block)
            if ascii_body.strip() and not block.get("diagram_text"):
                block["diagram_text"] = ascii_body


def _extract_part_sections(blocks: list[Any], limit: int = 8) -> list[str]:
    sections: list[str] = []
    for block in blocks:
        if not isinstance(block, dict):
            continue
        if str(block.get("type", "")).strip().lower() != "heading":
            continue
        level = block.get("level", 1)
        if isinstance(level, int) and level <= 2:
            title = str(block.get("text") or block.get("title") or "").strip()
            if title:
                sections.append(title)
                if len(sections) >= limit:
                    break
    return sections


def _normalize_chapter_parts_field(meta: dict[str, Any]) -> None:
    """Garante que `chapter_parts` seja sempre lista de dicts `{part_number, part_title, reading_time}`."""
    raw_parts = meta.get("chapter_parts")
    if not isinstance(raw_parts, list):
        return
    normalized: list[dict[str, Any]] = []
    for idx, entry in enumerate(raw_parts, start=1):
        if isinstance(entry, dict):
            normalized.append(
                {
                    "part_number": entry.get("part_number", idx),
                    "part_title": entry.get("part_title") or entry.get("title") or "",
                    "reading_time": entry.get("reading_time") or "",
                }
            )
        elif isinstance(entry, str) and entry.strip():
            text = entry.strip()
            m = re.match(r"^Parte\s+(\d+)\s*[-—–:]\s*(.+)$", text, flags=re.IGNORECASE)
            if m:
                pnum: Any = int(m.group(1))
                ptitle = m.group(2).strip()
            else:
                pnum = idx
                ptitle = text
            normalized.append({"part_number": pnum, "part_title": ptitle, "reading_time": ""})
    meta["chapter_parts"] = normalized


def _normalize_content_blocks(doc: dict[str, Any]) -> None:
    top_meta = doc.get("metadata")
    if isinstance(top_meta, dict):
        _normalize_chapter_parts_field(top_meta)

    content = doc.get("content")
    if isinstance(content, list):
        _normalize_block_list(content)
        if isinstance(top_meta, dict) and not top_meta.get("part_sections"):
            top_meta["part_sections"] = _extract_part_sections(content)

    parts = doc.get("parts")
    if isinstance(parts, list):
        # Mapeia as partes por capitulo para enriquecer a abertura de cada capitulo
        parts_by_chapter: dict[Any, list[dict[str, Any]]] = {}
        for part in parts:
            if not isinstance(part, dict):
                continue
            p_content = part.get("content")
            if isinstance(p_content, list):
                _normalize_block_list(p_content)
            p_meta = part.get("metadata")
            if isinstance(p_meta, dict):
                if isinstance(p_content, list) and not p_meta.get("part_sections"):
                    p_meta["part_sections"] = _extract_part_sections(p_content)
                ch_num = p_meta.get("chapter_number")
                if ch_num is not None:
                    parts_by_chapter.setdefault(ch_num, []).append(
                        {
                            "part_number": p_meta.get("part_number"),
                            "part_title": p_meta.get("part_title") or p_meta.get("title") or "",
                            "reading_time": p_meta.get("reading_time") or "",
                        }
                    )

        for part in parts:
            if not isinstance(part, dict):
                continue
            p_meta = part.get("metadata")
            if isinstance(p_meta, dict):
                if p_meta.get("chapter_parts"):
                    _normalize_chapter_parts_field(p_meta)
                else:
                    ch_num = p_meta.get("chapter_number")
                    if ch_num in parts_by_chapter:
                        p_meta["chapter_parts"] = parts_by_chapter[ch_num]


def _decode_base64_payload(b64_value: str) -> tuple[bytes, str | None]:
    s = b64_value.strip()
    content_type = None
    if "base64," in s:
        prefix, s = s.split("base64,", 1)
        if prefix.startswith("data:"):
            content_type = prefix[5:].split(";", 1)[0].strip().lower()
    return base64.b64decode(s, validate=False), content_type


def _download_remote_bytes(url: str, *, allow_private_urls: bool, timeout: int) -> tuple[bytes, str | None]:
    safe_url = validate_external_url(url, allow_private=allow_private_urls)
    req = Request(safe_url, headers=_external_fetch_headers())
    with urlopen(req, timeout=timeout) as resp:
        data = resp.read()
        ctype = (resp.headers.get("Content-Type") or "").lower() or None
    return data, ctype


def _resolve_local_asset(raw_path: str, asset_base_dir: Path | None) -> Path | None:
    candidate = Path(raw_path)
    if candidate.is_absolute():
        return candidate if candidate.exists() and candidate.is_file() else None
    if asset_base_dir is not None:
        resolved = (asset_base_dir / candidate).resolve()
        if resolved.exists() and resolved.is_file():
            return resolved
    return None


def _read_local_file_bytes(path: Path, retries: int = 3) -> bytes:
    """Le arquivo local de forma segura mesmo em mounts FUSE (ex.: OneDrive/rclone)."""
    last_exc: Exception | None = None
    for attempt in range(retries):
        try:
            with path.open("rb") as fh:
                return fh.read()
        except OSError as exc:
            last_exc = exc
            if attempt < retries - 1:
                time.sleep(0.25 * (attempt + 1))
    assert last_exc is not None
    raise last_exc


def _write_cover_image(
    job_dir: Path,
    document: dict[str, Any],
    *,
    asset_base_dir: Path | None = None,
    allow_private_urls: bool = False,
    fetch_timeout: int = 25,
) -> list[str]:
    """Suporta cover_image_base64, cover_image_path (CLI local) e cover_image_url (com anti-SSRF)."""
    warnings: list[str] = []
    meta = document.get("metadata", {}) if isinstance(document, dict) else {}
    if not isinstance(meta, dict):
        return warnings

    b64 = meta.get("cover_image_base64")
    local_path = meta.get("cover_image_path")
    url = meta.get("cover_image_url")

    if b64:
        try:
            data, content_type = _decode_base64_payload(b64)
            out_path = job_dir / f"cover{_pick_image_extension(data, content_type)}"
            out_path.write_bytes(data)
            meta["cover_image_path"] = out_path.name
            meta["cover_image_file"] = out_path.name
            meta.pop("cover_image_base64", None)
        except Exception as e:
            warnings.append(f"Falha ao decodificar cover_image_base64: {e}")

    elif local_path:
        resolved = _resolve_local_asset(str(local_path), asset_base_dir)
        if resolved is not None:
            ext = resolved.suffix.lower() if resolved.suffix else ".png"
            out_path = job_dir / f"cover{ext}"
            out_path.write_bytes(_read_local_file_bytes(resolved))
            meta["cover_image_path"] = out_path.name
            meta["cover_image_file"] = out_path.name
        elif not (job_dir / str(local_path)).exists():
            warnings.append(f"Arquivo de capa local nao encontrado: '{local_path}'")
            meta.pop("cover_image_path", None)
            meta.pop("cover_image_file", None)

    elif url:
        try:
            data, ctype = _download_remote_bytes(
                str(url),
                allow_private_urls=allow_private_urls,
                timeout=fetch_timeout,
            )
            out_path = job_dir / f"cover{_pick_image_extension(data, ctype)}"
            out_path.write_bytes(data)
            meta["cover_image_path"] = out_path.name
            meta["cover_image_file"] = out_path.name
        except UnsafeURLError as e:
            warnings.append(f"cover_image_url bloqueada: {e}")
        except Exception as e:
            warnings.append(f"Falha ao baixar cover_image_url: {e}")

    document["metadata"] = meta
    return warnings


def _prepare_media_in_blocks(
    blocks: list[Any],
    job_dir: Path,
    counter: list[int],
    *,
    asset_base_dir: Path | None,
    allow_private_urls: bool,
    fetch_timeout: int,
) -> list[str]:
    warnings: list[str] = []
    for block in blocks:
        if not isinstance(block, dict):
            continue
        block_type = str(block.get("type", "")).strip().lower()
        if block_type not in {"image", "diagram"}:
            continue

        counter[0] += 1
        idx = counter[0]

        svg_inline = block.get("svg")
        b64 = block.get("base64") or block.get("image_base64")
        local_src = block.get("path") or block.get("image_path") or block.get("src")
        remote_url = block.get("url") or block.get("image_url")

        if isinstance(svg_inline, str) and svg_inline.strip():
            out_path = job_dir / f"media_{idx}.svg"
            out_path.write_text(svg_inline.strip(), encoding="utf-8")
            block["resolved_path"] = out_path.name
            block["svg_file"] = out_path.name
            block.pop("svg", None)
            continue

        if isinstance(b64, str) and b64.strip():
            try:
                data, ctype = _decode_base64_payload(b64)
                out_path = job_dir / f"media_{idx}{_pick_image_extension(data, ctype)}"
                out_path.write_bytes(data)
                block["resolved_path"] = out_path.name
                block["svg_file"] = out_path.name
                block.pop("base64", None)
                block.pop("image_base64", None)
            except Exception as exc:
                warnings.append(f"Falha ao decodificar base64 do bloco {block_type} #{idx}: {exc}")
            continue

        if isinstance(local_src, str) and local_src.strip():
            resolved = _resolve_local_asset(local_src.strip(), asset_base_dir)
            if resolved is not None:
                ext = resolved.suffix.lower() or ".png"
                out_path = job_dir / f"media_{idx}{ext}"
                shutil.copy2(resolved, out_path)
                block["resolved_path"] = out_path.name
                block["svg_file"] = out_path.name
            else:
                warnings.append(f"Arquivo de midia local nao encontrado para {block_type}: '{local_src}'")
            continue

        if isinstance(remote_url, str) and remote_url.strip():
            try:
                data, ctype = _download_remote_bytes(
                    remote_url.strip(),
                    allow_private_urls=allow_private_urls,
                    timeout=fetch_timeout,
                )
                out_path = job_dir / f"media_{idx}{_pick_image_extension(data, ctype)}"
                out_path.write_bytes(data)
                block["resolved_path"] = out_path.name
                block["svg_file"] = out_path.name
            except UnsafeURLError as exc:
                warnings.append(f"URL de midia bloqueada no bloco {block_type} #{idx}: {exc}")
            except Exception as exc:
                warnings.append(f"Falha ao baixar midia do bloco {block_type} #{idx}: {exc}")

    return warnings


def _prepare_content_media(
    job_dir: Path,
    document: dict[str, Any],
    *,
    asset_base_dir: Path | None,
    allow_private_urls: bool,
    fetch_timeout: int,
) -> list[str]:
    warnings: list[str] = []
    counter = [0]

    content = document.get("content")
    if isinstance(content, list):
        warnings.extend(
            _prepare_media_in_blocks(
                content,
                job_dir,
                counter,
                asset_base_dir=asset_base_dir,
                allow_private_urls=allow_private_urls,
                fetch_timeout=fetch_timeout,
            )
        )

    parts = document.get("parts")
    if isinstance(parts, list):
        for part in parts:
            if isinstance(part, dict) and isinstance(part.get("content"), list):
                part_base = Path(part["_asset_base_dir"]) if part.get("_asset_base_dir") else asset_base_dir
                warnings.extend(
                    _prepare_media_in_blocks(
                        part["content"],
                        job_dir,
                        counter,
                        asset_base_dir=part_base,
                        allow_private_urls=allow_private_urls,
                        fetch_timeout=fetch_timeout,
                    )
                )
                part.pop("_asset_base_dir", None)

    return warnings


def _normalize_paper_size(paper_size: str | None) -> tuple[str, list[str]]:
    if not paper_size or not str(paper_size).strip():
        return "a4", []
    cleaned = str(paper_size).strip().lower()
    if cleaned in SUPPORTED_PAPER_SIZES:
        return cleaned, []
    return "a4", [
        f"options.paper_size '{paper_size}' nao suportado (use: {', '.join(sorted(SUPPORTED_PAPER_SIZES))}); usando 'a4'."
    ]


@dataclass
class RenderResult:
    file_name: str
    warnings: list[str] = field(default_factory=list)
    headers: dict[str, str] = field(default_factory=dict)


def _build_typst_command(
    main_typ_path: Path,
    output_pdf_path: Path,
    *,
    root_dir: Path,
    typst_bin: str,
    pdf_standard: str | None,
    font_paths: list[Path],
) -> list[str]:
    cmd = [typst_bin, "compile", "--root", str(root_dir)]
    for font_dir in font_paths:
        if font_dir.exists() and font_dir.is_dir():
            cmd.extend(["--font-path", str(font_dir)])
    if pdf_standard:
        cmd.extend(["--pdf-standard", pdf_standard])
    cmd.extend([str(main_typ_path), str(output_pdf_path)])
    return cmd


def _compute_typst_timeout(
    doc: dict[str, Any],
    base_timeout: int,
    override_timeout: int | None,
    *,
    has_custom_theme: bool = False,
) -> int:
    if override_timeout is not None:
        return max(5, override_timeout)
    meta = doc.get("metadata", {}) if isinstance(doc, dict) else {}
    mode = str(meta.get("mode", "part")).strip().lower() if isinstance(meta, dict) else "part"
    if mode == "book":
        parts = doc.get("parts")
        num_parts = len(parts) if isinstance(parts, list) else 1
        scaled = min(600, 60 + num_parts * 5)
        return max(base_timeout, scaled)
    if has_custom_theme:
        return min(base_timeout, 20)
    return base_timeout


def _sanitize_header_value(value: str, limit: int = 200) -> str:
    first_line = (value or "").splitlines()[0] if (value or "").strip() else "Erro de compilacao no custom_theme_typ"
    cleaned = re.sub(r"[\r\n\t]+", " ", first_line).strip()
    cleaned = cleaned.encode("latin-1", errors="replace").decode("latin-1")
    return cleaned[:limit]


def _write_verified_pdf(src_pdf: Path, dst_pdf: Path) -> None:
    """Grava o PDF no destino com flush/fsync e confirma que o arquivo existe no disco.

    Evita `shutil.copy2` (copystat/xattr) que pode ter comportamento inesperado em
    montagens FUSE/OneDrive/NTFS.
    """
    if not src_pdf.exists() or src_pdf.stat().st_size == 0:
        raise RuntimeError(f"Typst finalizou sem gerar PDF valido em {src_pdf}.")

    dst_pdf.parent.mkdir(parents=True, exist_ok=True)
    data = src_pdf.read_bytes()
    with dst_pdf.open("wb") as fh:
        fh.write(data)
        fh.flush()
        os.fsync(fh.fileno())

    if not dst_pdf.exists() or dst_pdf.stat().st_size == 0:
        raise RuntimeError(
            f"Falha ao gravar o PDF no destino '{dst_pdf}': arquivo nao encontrado apos escrita."
        )


def render_typst_detailed(
    template_id: str,
    document: dict[str, Any],
    pdf_standard: str | None = None,
    *,
    paper_size: str | None = None,
    output_path: Path | None = None,
    asset_base_dir: Path | None = None,
    cleanup_job: bool | None = None,
    extra_font_paths: list[Path] | None = None,
    timeout_seconds: int | None = None,
    theme_id: str | None = None,
    custom_theme_typ: str | None = None,
    fallback_to_default_theme: bool = False,
) -> RenderResult:
    """Compila um documento estruturado em PDF via Typst com suporte a `theme_id` e `custom_theme_typ`.

    Precedencia de tema:
      1. `custom_theme_typ` (sobrescreve `theme_id`, validado e isolado com `--root <job_dir>`).
      2. `theme_id` (carrega `templates/livro_tecnico_v2/themes/<theme_id>.typ`).
      3. `theme.typ` padrao de `livro_tecnico_v2`.
    """
    ensure_dirs()
    settings = get_settings()
    response_headers: dict[str, str] = {}

    effective_template = SUPPORTED_TEMPLATE_ID
    template_dir = TEMPLATES_DIR / effective_template
    if not template_dir.exists():
        raise FileNotFoundError(f"Template não encontrado: {effective_template}")

    # Permite tambem custom_theme_typ/theme_id vindo dentro de document.options (ou metadata.theme_id)
    doc_options = document.get("options") if isinstance(document, dict) and isinstance(document.get("options"), dict) else {}
    doc_meta = document.get("metadata") if isinstance(document, dict) and isinstance(document.get("metadata"), dict) else {}

    raw_custom = custom_theme_typ if custom_theme_typ is not None else doc_options.get("custom_theme_typ")
    effective_custom_theme = raw_custom if isinstance(raw_custom, str) and raw_custom.strip() else None

    raw_theme_id = theme_id if theme_id is not None else (doc_options.get("theme_id") or doc_meta.get("theme_id"))
    effective_theme_id = str(raw_theme_id).strip() if isinstance(raw_theme_id, str) and raw_theme_id.strip() else None

    effective_fallback = bool(
        fallback_to_default_theme or doc_options.get("fallback_to_default_theme", False)
    )

    warnings: list[str] = []
    selected_theme_file: Path | None = None

    if effective_custom_theme is not None:
        validate_custom_theme(effective_custom_theme)
    elif effective_theme_id is not None:
        try:
            selected_theme_file = resolve_theme_file(effective_theme_id)
        except ThemeValidationError as exc:
            if effective_fallback:
                err_summary = _sanitize_header_value(str(exc))
                response_headers["X-Theme-Fallback"] = "true"
                response_headers["X-Theme-Error"] = err_summary
                warnings.append(f"{exc} Fallback para theme.typ padrao aplicado.")
            else:
                raise

    doc = copy.deepcopy(document) if isinstance(document, dict) else {}

    warnings.extend(validate_document(doc))
    if template_id != effective_template:
        warnings.append(
            f"template_id '{template_id}' ignorado; renderizacao forçada para '{effective_template}'."
        )
    warnings.extend(cover_usage_warnings(effective_template, doc))

    normalized_paper, paper_warnings = _normalize_paper_size(
        paper_size or (doc.get("options", {}) or {}).get("paper_size")
    )
    warnings.extend(paper_warnings)
    cleaned_options = {
        k: v
        for k, v in (doc.get("options") if isinstance(doc.get("options"), dict) else {}).items()
        if k not in {"custom_theme_typ", "fallback_to_default_theme", "theme_id"}
    }
    doc["options"] = {
        **cleaned_options,
        "paper_size": normalized_paper,
        "pdf_standard": pdf_standard,
        "theme_id": effective_theme_id if effective_custom_theme is None else None,
    }

    _normalize_color_payload(doc)
    _normalize_visual_metadata(doc)
    _normalize_content_blocks(doc)

    job_id = uuid.uuid4().hex
    job_dir = JOBS_DIR / job_id
    job_dir.mkdir(parents=True, exist_ok=True)

    # Copia arquivos do template (main.typ, helpers.typ, theme.typ)
    for item in template_dir.iterdir():
        target = job_dir / item.name
        if item.is_file():
            shutil.copy2(item, target)

    # Aplica tema selecionado (custom_theme_typ > theme_id > theme.typ padrao) apenas no job isolado
    if effective_custom_theme is not None:
        (job_dir / "theme.typ").write_text(effective_custom_theme, encoding="utf-8")
    elif selected_theme_file is not None:
        shutil.copy2(selected_theme_file, job_dir / "theme.typ")

    # Prepara capa e midias/diagramas antes de escrever input.json
    warnings.extend(
        _write_cover_image(
            job_dir,
            doc,
            asset_base_dir=asset_base_dir,
            allow_private_urls=settings.allow_private_urls,
            fetch_timeout=settings.external_fetch_timeout_seconds,
        )
    )
    warnings.extend(
        _prepare_content_media(
            job_dir,
            doc,
            asset_base_dir=asset_base_dir,
            allow_private_urls=settings.allow_private_urls,
            fetch_timeout=settings.external_fetch_timeout_seconds,
        )
    )

    input_json_path = job_dir / "input.json"
    is_book_mode = str((doc.get("metadata") or {}).get("mode", "")).strip().lower() == "book"
    if is_book_mode:
        input_json_path.write_text(
            json.dumps(doc, ensure_ascii=False, separators=(",", ":")),
            encoding="utf-8",
        )
    else:
        input_json_path.write_text(json.dumps(doc, ensure_ascii=False, indent=2), encoding="utf-8")

    output_pdf_path = job_dir / "output.pdf"
    main_typ_path = job_dir / "main.typ"

    font_paths: list[Path] = []
    if FONTS_DIR.exists():
        font_paths.append(FONTS_DIR)
    if settings.extra_font_path:
        for raw_dir in settings.extra_font_path.split(os.pathsep):
            if raw_dir.strip():
                font_paths.append(Path(raw_dir.strip()))
    if extra_font_paths:
        font_paths.extend(extra_font_paths)

    cmd = _build_typst_command(
        main_typ_path,
        output_pdf_path,
        root_dir=job_dir,
        typst_bin=settings.typst_bin,
        pdf_standard=pdf_standard,
        font_paths=font_paths,
    )

    effective_timeout = _compute_typst_timeout(
        doc,
        settings.typst_timeout_seconds,
        timeout_seconds,
        has_custom_theme=effective_custom_theme is not None,
    )

    def _run_typst() -> subprocess.CompletedProcess[str]:
        try:
            return subprocess.run(
                cmd,
                cwd=job_dir,
                capture_output=True,
                text=True,
                check=False,
                timeout=effective_timeout,
            )
        except FileNotFoundError as e:
            raise RuntimeError(
                f"Binario '{settings.typst_bin}' nao encontrado no PATH. "
                f"Instale o Typst CLI ou configure TYPST_BIN no .env. (job preservado em {job_dir})"
            ) from e
        except subprocess.TimeoutExpired as e:
            raise RuntimeError(
                "Timeout no Typst: compilacao excedeu "
                f"{effective_timeout}s (template={effective_template}, job_id={job_id}, job_dir={job_dir})."
            ) from e

    result = _run_typst()

    if result.returncode != 0:
        stderr = _clip_error_text((result.stderr or "").strip())
        stdout = _clip_error_text((result.stdout or "").strip())

        if effective_custom_theme is not None:
            if effective_fallback:
                shutil.copy2(template_dir / "theme.typ", job_dir / "theme.typ")
                retry = _run_typst()
                if retry.returncode != 0:
                    retry_err = _clip_error_text((retry.stderr or "").strip())
                    retry_out = _clip_error_text((retry.stdout or "").strip())
                    raise RuntimeError(
                        f"Erro no Typst mesmo apos fallback para tema padrao (job preservado em {job_dir}):\n"
                        f"STDOUT:\n{retry_out}\n\nSTDERR:\n{retry_err}"
                    )
                err_summary = _sanitize_header_value(stderr)
                response_headers["X-Theme-Fallback"] = "true"
                response_headers["X-Theme-Error"] = err_summary
                warnings.append(f"custom_theme_typ falhou; fallback para theme.typ padrao aplicado ({err_summary}).")
            else:
                raise CustomThemeCompileError(
                    "Erro de compilação no custom_theme_typ",
                    typst_stderr=stderr,
                    typst_stdout=stdout,
                )
        else:
            raise RuntimeError(
                f"Erro no Typst (job preservado em {job_dir}):\nSTDOUT:\n{stdout}\n\nSTDERR:\n{stderr}"
            )

    if output_path is not None:
        _write_verified_pdf(output_pdf_path, output_path)
        returned_name = str(output_path)
    else:
        final_name = _build_pdf_filename(doc, job_id)
        final_path = STORAGE_DIR / final_name
        _write_verified_pdf(output_pdf_path, final_path)
        returned_name = final_name

    should_cleanup = settings.cleanup_successful_jobs if cleanup_job is None else cleanup_job
    if should_cleanup:
        shutil.rmtree(job_dir, ignore_errors=True)

    return RenderResult(file_name=returned_name, warnings=warnings, headers=response_headers)


def render_typst(
    template_id: str,
    document: dict[str, Any],
    pdf_standard: str | None = None,
    *,
    paper_size: str | None = None,
    output_path: Path | None = None,
    asset_base_dir: Path | None = None,
    cleanup_job: bool | None = None,
    extra_font_paths: list[Path] | None = None,
    timeout_seconds: int | None = None,
    theme_id: str | None = None,
    custom_theme_typ: str | None = None,
    fallback_to_default_theme: bool = False,
) -> tuple[str, list[str]]:
    """Wrapper retrocompativel que retorna `(file_name, warnings)`."""
    res = render_typst_detailed(
        template_id,
        document,
        pdf_standard,
        paper_size=paper_size,
        output_path=output_path,
        asset_base_dir=asset_base_dir,
        cleanup_job=cleanup_job,
        extra_font_paths=extra_font_paths,
        timeout_seconds=timeout_seconds,
        theme_id=theme_id,
        custom_theme_typ=custom_theme_typ,
        fallback_to_default_theme=fallback_to_default_theme,
    )
    return res.file_name, res.warnings
