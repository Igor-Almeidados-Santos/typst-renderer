from typing import Any, List, Optional
from pydantic import BaseModel, Field


class RenderOptions(BaseModel):
    paper_size: str = Field(
        default="A4",
        description="Tamanho da pagina suportado pelo template: A4, A5, letter, 6x9, trade, royal.",
    )
    pdf_standard: Optional[str] = Field(default=None)
    theme_id: Optional[str] = Field(
        default=None,
        description="Identificador de um tema embutido em templates/livro_tecnico_v2/themes/<theme_id>.typ.",
    )
    custom_theme_typ: Optional[str] = Field(
        default=None,
        description="Codigo-fonte Typst completo de um theme.typ customizado (max. 64 KB). Sobrescreve theme_id.",
    )
    fallback_to_default_theme: bool = Field(
        default=False,
        description="Quando True, recompila com o theme.typ padrao se o tema customizado ou theme_id falhar.",
    )


class RenderRequest(BaseModel):
    template_id: str = Field(default="livro_tecnico_v2", examples=["livro_tecnico_v2"])
    document: dict[str, Any]
    options: Optional[RenderOptions] = None


class RenderWrappedPayload(BaseModel):
    document: dict[str, Any]
    options: Optional[RenderOptions] = None


class RenderRequestWrapped(BaseModel):
    template_id: str = Field(default="livro_tecnico_v2", examples=["livro_tecnico_v2"])
    payload: RenderWrappedPayload


class RenderResponse(BaseModel):
    success: bool
    file_url: str
    warnings: List[str] = Field(default_factory=list)


class TemplatesResponse(BaseModel):
    templates: List[str]
    default: str
    themes: List[str] = Field(default_factory=list)


class UploadCoverResponse(BaseModel):
    success: bool
    cover_image_url: str
    filename: str


class BrandPalette(BaseModel):
    brand_primary: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_secondary: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_accent: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_ink: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_muted: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_line: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")
    brand_tint: str = Field(..., pattern=r"^#[0-9A-Fa-f]{6}$")


class Typography(BaseModel):
    font_title: str = Field(default="IBM Plex Sans")
    font_body: str = Field(default="IBM Plex Serif")
    font_mono: str = Field(default="IBM Plex Mono")


class GenerateCoverImageRequest(BaseModel):
    book_title: str
    subtitle: Optional[str] = None
    visual_concept: str
    illustration_brief: str
    palette: BrandPalette
    typography: Typography = Field(default_factory=Typography)
    style_keywords: List[str] = Field(default_factory=list)
    aspect_ratio: str = Field(default="2:3", pattern=r"^\d+:\d+$")
    output_format: str = Field(default="png")
    render_text_in_image: bool = Field(default=False)
    safe_mode: bool = Field(default=True)


class GenerateCoverImageResponse(BaseModel):
    success: bool
    image_url: str
    mime_type: str
    prompt_used: str
