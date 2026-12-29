from __future__ import annotations

import re
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote

from fastapi import Depends, FastAPI, File, Header, HTTPException, Response, UploadFile
from fastapi.staticfiles import StaticFiles

from app.config import get_settings
from app.image_service import generate_cover_image_asset
from app.models import (
    GenerateCoverImageRequest,
    GenerateCoverImageResponse,
    RenderRequest,
    RenderRequestWrapped,
    RenderResponse,
    TemplatesResponse,
    UploadCoverResponse,
)
from app.renderer import list_templates, list_themes, render_typst_detailed
from app.security import CustomThemeCompileError, ThemeValidationError, verify_api_key

BASE_DIR = Path(__file__).resolve().parent.parent
STORAGE_DIR = BASE_DIR / "storage"
ASSETS_DIR = BASE_DIR / "assets"

app = FastAPI(title="Typst Renderer API", version="3.0.0")

STORAGE_DIR.mkdir(parents=True, exist_ok=True)
ASSETS_DIR.mkdir(parents=True, exist_ok=True)

app.mount("/files", StaticFiles(directory=STORAGE_DIR), name="files")
app.mount("/assets", StaticFiles(directory=ASSETS_DIR), name="assets")


def _require_api_key(x_api_key: str | None = Header(default=None, alias="X-API-Key")) -> None:
    settings = get_settings()
    if not verify_api_key(x_api_key, settings.api_key):
        raise HTTPException(status_code=401, detail="X-API-Key ausente ou invalida.")


@app.get("/health")
def health():
    return {"status": "ok"}


def _public_base() -> str:
    return get_settings().normalized_public_base_url


def _public_file_url(file_name: str) -> str:
    return f"{_public_base()}/files/{quote(file_name)}"


def _public_asset_url(filename: str) -> str:
    return f"{_public_base()}/assets/{quote(filename)}"


def _safe_name(name: str) -> str:
    name = name.strip().replace(" ", "-")
    name = re.sub(r"[^a-zA-Z0-9._-]", "", name)
    return name or "cover.png"


def _pick_upload_file(*candidates: UploadFile | None) -> UploadFile:
    for candidate in candidates:
        if candidate is not None:
            return candidate

    raise HTTPException(
        status_code=400,
        detail="Nenhum arquivo enviado. Use multipart/form-data com um dos campos: file, cover, image ou arquivo.",
    )


def _cover_extension_from_name_or_type(name: str | None, content_type: str | None) -> str:
    ext = (Path(name or "").suffix or "").lower()
    if ext in [".png", ".jpg", ".jpeg", ".webp"]:
        return ext

    value = (content_type or "").lower()
    if "jpeg" in value or "jpg" in value:
        return ".jpg"
    if "png" in value:
        return ".png"
    if "webp" in value:
        return ".webp"
    return ".png"


def _store_cover_bytes(content: bytes, original_name: str, content_type: str | None = None) -> UploadCoverResponse:
    if not content:
        raise HTTPException(status_code=400, detail="Arquivo vazio")

    ext = _cover_extension_from_name_or_type(original_name, content_type)
    if ext not in [".png", ".jpg", ".jpeg", ".webp"]:
        raise HTTPException(status_code=400, detail="Formato inválido. Use png/jpg/jpeg/webp.")

    ts = datetime.now(timezone.utc).strftime("%Y%m%d%H%M%S")
    safe_original = _safe_name(Path(original_name).stem or "cover")
    filename = f"cover_{safe_original}_{ts}{ext}"

    out_path = ASSETS_DIR / filename
    out_path.write_bytes(content)

    return UploadCoverResponse(
        success=True,
        cover_image_url=_public_asset_url(filename),
        filename=filename,
    )


@app.get("/templates", response_model=TemplatesResponse)
def get_templates():
    templates = list_templates()
    default = "livro_tecnico_v2" if "livro_tecnico_v2" in templates else ""
    return TemplatesResponse(templates=templates, default=default, themes=list_themes())


@app.get("/themes")
def get_themes():
    return {"themes": list_themes(), "default": "default"}


@app.post("/upload-cover", response_model=UploadCoverResponse, dependencies=[Depends(_require_api_key)])
async def upload_cover(
    file: UploadFile | None = File(default=None),
    cover: UploadFile | None = File(default=None),
    image: UploadFile | None = File(default=None),
    arquivo: UploadFile | None = File(default=None),
):
    """Upload de capa (PNG/JPG/WEBP). Salva em /assets e retorna cover_image_url pública."""
    try:
        upload = _pick_upload_file(file, cover, image, arquivo)

        if not upload.filename:
            raise HTTPException(status_code=400, detail="Arquivo sem filename")
        content = await upload.read()
        return _store_cover_bytes(content, upload.filename, upload.content_type)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Falha no upload: {e}")


@app.post(
    "/generate-cover-image",
    response_model=GenerateCoverImageResponse,
    dependencies=[Depends(_require_api_key)],
)
def generate_cover_image(req: GenerateCoverImageRequest):
    try:
        if req.output_format.lower() not in ["png", "jpg", "jpeg", "webp"]:
            raise HTTPException(status_code=400, detail="output_format invalido. Use png, jpg, jpeg ou webp.")

        content, mime_type, prompt_used = generate_cover_image_asset(req)
        stored = _store_cover_bytes(
            content,
            f"generated-{_safe_name(req.book_title)}",
            mime_type,
        )

        return GenerateCoverImageResponse(
            success=True,
            image_url=stored.cover_image_url,
            mime_type=mime_type,
            prompt_used=prompt_used,
        )
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Falha ao gerar imagem: {e}")


@app.post("/render-pdf", response_model=RenderResponse, dependencies=[Depends(_require_api_key)])
def render_pdf(payload: RenderRequest, response: Response):
    try:
        opts = payload.options
        result = render_typst_detailed(
            payload.template_id,
            payload.document,
            opts.pdf_standard if opts else None,
            paper_size=opts.paper_size if opts else None,
            theme_id=opts.theme_id if opts else None,
            custom_theme_typ=opts.custom_theme_typ if opts else None,
            fallback_to_default_theme=opts.fallback_to_default_theme if opts else False,
        )
        for header_name, header_val in result.headers.items():
            response.headers[header_name] = header_val
        return RenderResponse(
            success=True,
            file_url=_public_file_url(result.file_name),
            warnings=result.warnings,
        )
    except ThemeValidationError as e:
        raise HTTPException(status_code=422, detail=str(e))
    except CustomThemeCompileError as e:
        raise HTTPException(
            status_code=422,
            detail={
                "message": e.message,
                "typst_stderr": e.typst_stderr,
            },
        )
    except FileNotFoundError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except RuntimeError as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/render-pdf-wrapped", response_model=RenderResponse, dependencies=[Depends(_require_api_key)])
def render_pdf_wrapped(req: RenderRequestWrapped, response: Response):
    try:
        metadata = req.payload.document.get("metadata", {}) if isinstance(req.payload.document, dict) else {}
        mode = metadata.get("mode", "unknown") if isinstance(metadata, dict) else "unknown"
        started = time.perf_counter()
        print(f"[render-pdf-wrapped] start template_id={req.template_id} mode={mode}")
        opts = req.payload.options
        result = render_typst_detailed(
            req.template_id,
            req.payload.document,
            opts.pdf_standard if opts else None,
            paper_size=opts.paper_size if opts else None,
            theme_id=opts.theme_id if opts else None,
            custom_theme_typ=opts.custom_theme_typ if opts else None,
            fallback_to_default_theme=opts.fallback_to_default_theme if opts else False,
        )
        for header_name, header_val in result.headers.items():
            response.headers[header_name] = header_val
        elapsed = time.perf_counter() - started
        print(f"[render-pdf-wrapped] done template_id={req.template_id} mode={mode} elapsed={elapsed:.2f}s")
        return RenderResponse(
            success=True,
            file_url=_public_file_url(result.file_name),
            warnings=result.warnings,
        )
    except ThemeValidationError as e:
        print(f"[render-pdf-wrapped] theme-invalid template_id={req.template_id} error={e}")
        raise HTTPException(status_code=422, detail=str(e))
    except CustomThemeCompileError as e:
        print(f"[render-pdf-wrapped] theme-compile-error template_id={req.template_id} error={e.typst_stderr}")
        raise HTTPException(
            status_code=422,
            detail={
                "message": e.message,
                "typst_stderr": e.typst_stderr,
            },
        )
    except FileNotFoundError as e:
        print(f"[render-pdf-wrapped] fail template_id={req.template_id} error={e}")
        raise HTTPException(status_code=400, detail=str(e))
    except RuntimeError as e:
        print(f"[render-pdf-wrapped] fail template_id={req.template_id} error={e}")
        raise HTTPException(status_code=500, detail=str(e))


if __name__ == "__main__":
    import uvicorn

    settings = get_settings()
    uvicorn.run("app.main:app", host=settings.api_host, port=settings.api_port, reload=False)
