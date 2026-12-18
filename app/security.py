"""Utilitarios de seguranca: protecao contra SSRF e validacao de API key."""

from __future__ import annotations

import hmac
import ipaddress
import re
import socket
from urllib.parse import urlparse

MAX_THEME_BYTES = 65_536

REQUIRED_THEME_FNS: list[str] = [
    "apply-page-setup",
    "render-cover",
    "render-toc",
    "render-part-opening",
    "render-callout",
    "render-code",
    "render-table",
    "render-diagram",
    "render-checklist",
    "render-key-takeaways",
    "render-quote",
]

FORBIDDEN_THEME_PATTERNS: list[tuple[str, str]] = [
    (
        r"""(?:\.\.[\\/]|[\\/]\.\.|"[^"\n]*\.\.[^"\n]*"|'[^'\n]*\.\.[^'\n]*')""",
        "Path traversal ('..') não é permitido no custom_theme_typ.",
    ),
    (r"\b(read|csv|json|yaml|toml|xml|cbor)\s*\(", "Leitura direta de arquivos não é permitida no tema."),
    (r"#?\s*include\b", "Diretiva include não é permitida no custom_theme_typ."),
    (r'#?\s*import\s+(?!"helpers\.typ")', 'Apenas #import "helpers.typ" é permitido no custom_theme_typ.'),
    (r"""["']\s*(/|[A-Za-z]:\\)""", "Caminhos absolutos não são permitidos no custom_theme_typ."),
]


class UnsafeURLError(ValueError):
    """Levantada quando uma URL externa viola a politica anti-SSRF."""


class ThemeValidationError(ValueError):
    """Levantada quando custom_theme_typ viola limites, seguranca ou contrato de funcoes."""


class CustomThemeCompileError(RuntimeError):
    """Levantada quando o Typst falha ao compilar um custom_theme_typ (sem fallback)."""

    def __init__(self, message: str, *, typst_stderr: str = "", typst_stdout: str = ""):
        super().__init__(message)
        self.message = message
        self.typst_stderr = typst_stderr
        self.typst_stdout = typst_stdout


def validate_custom_theme(theme_src: str) -> None:
    """Valida tamanho (<= 64 KB), seguranca e presenca das 11 funcoes do contrato."""
    if not isinstance(theme_src, str) or not theme_src.strip():
        raise ThemeValidationError("custom_theme_typ vazio.")

    if len(theme_src.encode("utf-8")) > MAX_THEME_BYTES:
        raise ThemeValidationError("custom_theme_typ excede o limite de 64 KB.")

    for pattern, msg in FORBIDDEN_THEME_PATTERNS:
        if re.search(pattern, theme_src):
            raise ThemeValidationError(f"Tema rejeitado por segurança: {msg}")

    missing = [
        fn
        for fn in REQUIRED_THEME_FNS
        if not re.search(rf"#let\s+{re.escape(fn)}\s*\(", theme_src)
    ]
    if missing:
        raise ThemeValidationError(
            f"custom_theme_typ não implementa funções obrigatórias: {', '.join(missing)}"
        )


def _is_disallowed_ip(ip_obj: ipaddress.IPv4Address | ipaddress.IPv6Address) -> bool:
    return (
        ip_obj.is_private
        or ip_obj.is_loopback
        or ip_obj.is_link_local
        or ip_obj.is_multicast
        or ip_obj.is_reserved
        or ip_obj.is_unspecified
    )


def validate_external_url(url: str, *, allow_private: bool = False) -> str:
    """Valida se uma URL externa e segura para requisicao HTTP/HTTPS.

    Bloqueia esquemas nao HTTP(S) e enderecos que resolvam para IPs privados,
    loopback, link-local (ex.: metadata cloud 169.254.169.254) ou reservados,
    salvo quando `allow_private=True`.
    """
    cleaned = (url or "").strip()
    if not cleaned:
        raise UnsafeURLError("URL vazia.")

    parsed = urlparse(cleaned)
    if parsed.scheme.lower() not in {"http", "https"}:
        raise UnsafeURLError(f"Esquema de URL nao permitido: '{parsed.scheme}'. Use http ou https.")

    hostname = (parsed.hostname or "").strip().lower()
    if not hostname:
        raise UnsafeURLError("URL sem hostname valido.")

    if allow_private:
        return cleaned

    if hostname in {"localhost", "localhost.localdomain"} or hostname.endswith(".local") or hostname.endswith(".internal"):
        raise UnsafeURLError(f"Host local/interno bloqueado por seguranca (SSRF): '{hostname}'.")

    # Verifica IP literal diretamente antes de consultar DNS
    try:
        ip_literal = ipaddress.ip_address(hostname)
    except ValueError:
        ip_literal = None

    if ip_literal is not None:
        if _is_disallowed_ip(ip_literal):
            raise UnsafeURLError(f"Endereco IP privado/reservado bloqueado por seguranca (SSRF): '{hostname}'.")
        return cleaned

    try:
        addr_infos = socket.getaddrinfo(hostname, parsed.port or (443 if parsed.scheme == "https" else 80), type=socket.SOCK_STREAM)
    except OSError as exc:
        raise UnsafeURLError(f"Nao foi possivel resolver o host '{hostname}': {exc}") from exc

    if not addr_infos:
        raise UnsafeURLError(f"Host '{hostname}' nao retornou enderecos IP.")

    for info in addr_infos:
        raw_ip = info[4][0]
        try:
            ip_obj = ipaddress.ip_address(raw_ip)
        except ValueError as exc:
            raise UnsafeURLError(f"Endereco IP invalido resolvido para '{hostname}': {raw_ip}") from exc
        if _is_disallowed_ip(ip_obj):
            raise UnsafeURLError(
                f"Host '{hostname}' resolveu para IP privado/reservado ({raw_ip}) bloqueado por seguranca (SSRF)."
            )

    return cleaned


def verify_api_key(provided: str | None, expected: str) -> bool:
    """Compara API keys em tempo constante; permite acesso se `expected` estiver vazio."""
    if not expected:
        return True
    if not provided:
        return False
    return hmac.compare_digest(provided.strip(), expected.strip())
