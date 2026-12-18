"""Configuracao centralizada com suporte automatico a `.env`.

Usa `pydantic-settings` quando disponivel e inclui fallback leve em biblioteca
padrao para que o CLI local (`build_book.py`) funcione mesmo sem dependencias
de servidor instaladas.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
ENV_FILE = BASE_DIR / ".env"


def _parse_bool(value: str | None, default: bool) -> bool:
    if value is None:
        return default
    normalized = value.strip().lower()
    if normalized in {"1", "true", "yes", "on", "sim"}:
        return True
    if normalized in {"0", "false", "no", "off", "nao"}:
        return False
    return default


def _parse_int(value: str | None, default: int, minimum: int = 1) -> int:
    if value is None or not value.strip():
        return default
    try:
        return max(minimum, int(value.strip()))
    except ValueError:
        return default


def _parse_optional_int(value: str | None, minimum: int, maximum: int) -> int | None:
    if value is None or not value.strip():
        return None
    try:
        parsed = int(value.strip())
    except ValueError:
        return None
    return max(minimum, min(maximum, parsed))


def load_dotenv_file(env_path: Path = ENV_FILE, override: bool = False) -> dict[str, str]:
    """Carrega pares KEY=VALUE de um arquivo `.env` para `os.environ`."""
    loaded: dict[str, str] = {}
    if not env_path.exists() or not env_path.is_file():
        return loaded

    try:
        from dotenv import dotenv_values  # type: ignore

        raw_values = dotenv_values(env_path)
        for key, val in raw_values.items():
            if not key or val is None:
                continue
            loaded[key] = val
            if override or key not in os.environ:
                os.environ[key] = val
        return loaded
    except ImportError:
        pass

    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        if line.startswith("export "):
            line = line[len("export ") :].strip()
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if not key:
            continue
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {"'", '"'}:
            value = value[1:-1]
        loaded[key] = value
        if override or key not in os.environ:
            os.environ[key] = value

    return loaded


@dataclass(frozen=True)
class Settings:
    public_base_url: str = "http://127.0.0.1:8000"
    api_host: str = "127.0.0.1"
    api_port: int = 8000
    api_key: str = ""

    typst_bin: str = "typst"
    typst_timeout_seconds: int = 35
    cleanup_successful_jobs: bool = True
    extra_font_path: str = ""

    allow_private_urls: bool = False
    external_fetch_timeout_seconds: int = 25

    cover_image_provider: str = ""
    openai_api_key: str = ""
    openai_api_base_url: str = "https://api.openai.com"
    openai_image_model: str = "gpt-image-1"
    openai_image_quality: str = "high"
    openai_image_background: str = "opaque"
    openai_image_timeout: int = 60
    openai_image_compression: int | None = None

    cover_image_provider_url: str = ""
    cover_image_provider_api_key: str = ""
    cover_image_provider_timeout: int = 45

    @property
    def normalized_public_base_url(self) -> str:
        return self.public_base_url.strip().rstrip("/") or "http://127.0.0.1:8000"


def get_settings(env_path: Path = ENV_FILE) -> Settings:
    """Carrega `.env` (sem sobrescrever variaveis ja definidas no shell) e retorna `Settings`."""
    load_dotenv_file(env_path, override=False)

    return Settings(
        public_base_url=os.getenv("PUBLIC_BASE_URL", "http://127.0.0.1:8000").strip() or "http://127.0.0.1:8000",
        api_host=os.getenv("API_HOST", "127.0.0.1").strip() or "127.0.0.1",
        api_port=_parse_int(os.getenv("API_PORT"), default=8000, minimum=1),
        api_key=os.getenv("API_KEY", "").strip(),
        typst_bin=os.getenv("TYPST_BIN", "typst").strip() or "typst",
        typst_timeout_seconds=_parse_int(os.getenv("TYPST_TIMEOUT_SECONDS"), default=35, minimum=5),
        cleanup_successful_jobs=_parse_bool(os.getenv("CLEANUP_SUCCESSFUL_JOBS"), default=True),
        extra_font_path=os.getenv("EXTRA_FONT_PATH", "").strip(),
        allow_private_urls=_parse_bool(os.getenv("ALLOW_PRIVATE_URLS"), default=False),
        external_fetch_timeout_seconds=_parse_int(os.getenv("EXTERNAL_FETCH_TIMEOUT_SECONDS"), default=25, minimum=5),
        cover_image_provider=os.getenv("COVER_IMAGE_PROVIDER", "").strip().lower(),
        openai_api_key=os.getenv("OPENAI_API_KEY", "").strip(),
        openai_api_base_url=(os.getenv("OPENAI_API_BASE_URL", "https://api.openai.com").strip() or "https://api.openai.com").rstrip("/"),
        openai_image_model=os.getenv("OPENAI_IMAGE_MODEL", "gpt-image-1").strip() or "gpt-image-1",
        openai_image_quality=os.getenv("OPENAI_IMAGE_QUALITY", "high").strip().lower() or "high",
        openai_image_background=os.getenv("OPENAI_IMAGE_BACKGROUND", "opaque").strip().lower() or "opaque",
        openai_image_timeout=_parse_int(os.getenv("OPENAI_IMAGE_TIMEOUT"), default=60, minimum=5),
        openai_image_compression=_parse_optional_int(os.getenv("OPENAI_IMAGE_COMPRESSION"), minimum=0, maximum=100),
        cover_image_provider_url=os.getenv("COVER_IMAGE_PROVIDER_URL", "").strip(),
        cover_image_provider_api_key=os.getenv("COVER_IMAGE_PROVIDER_API_KEY", "").strip(),
        cover_image_provider_timeout=_parse_int(os.getenv("COVER_IMAGE_PROVIDER_TIMEOUT"), default=45, minimum=5),
    )
