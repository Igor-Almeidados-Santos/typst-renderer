"""Pipeline CLI local para validacao e compilacao em lote de livros Typst.

Aceita uma pasta de arquivos JSON, um arquivo `.zip` ou um unico `.json`.
Gera:
  1. PDFs individuais por parte (ideal para NotebookLM / blocos de estudo de 60 min).
  2. PDF completo unificado do livro (nativamente via `mode="book"` com sumario
     clicavel real e paginacao continua, ou via mesclagem de PDFs com pypdf/pikepdf).
"""

from __future__ import annotations

import copy
import json
import os
import tempfile
import zipfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable

from app.renderer import (
    SUPPORTED_TEMPLATE_ID,
    _build_pdf_filename,
    _int_or_none,
    _safe_pdf_filename_part,
    render_typst,
)
from app.validator import cover_usage_warnings, validate_document


@dataclass
class LoadedBookDocument:
    source_path: Path
    template_id: str
    document: dict[str, Any]
    paper_size: str | None = None
    pdf_standard: str | None = None
    theme_id: str | None = None
    custom_theme_typ: str | None = None
    fallback_to_default_theme: bool = False

    @property
    def metadata(self) -> dict[str, Any]:
        meta = self.document.get("metadata", {})
        return meta if isinstance(meta, dict) else {}

    @property
    def mode(self) -> str:
        return str(self.metadata.get("mode", "part")).strip().lower()

    @property
    def chapter_number(self) -> int:
        val = _int_or_none(self.metadata.get("chapter_number"))
        return val if val is not None else 0

    @property
    def part_number(self) -> int:
        val = _int_or_none(self.metadata.get("part_number"))
        return val if val is not None else 0

    def sort_key(self) -> tuple[int, int, int, str]:
        mode_order = {"cover": 0, "toc": 1, "part": 2, "book": 3}.get(self.mode, 4)
        return (mode_order, self.chapter_number, self.part_number, self.source_path.name.lower())


@dataclass
class BuildReport:
    book_title: str
    output_dir: Path
    validated_files: int = 0
    part_pdfs: list[Path] = field(default_factory=list)
    unified_pdf: Path | None = None
    warnings: list[tuple[str, str]] = field(default_factory=list)
    errors: list[tuple[str, str]] = field(default_factory=list)

    @property
    def ok(self) -> bool:
        return len(self.errors) == 0


def unwrap_document_payload(
    raw: dict[str, Any],
) -> tuple[str, dict[str, Any], str | None, str | None, str | None, str | None, bool]:
    """Aceita payload direto (`{metadata, content}`), `RenderRequest` ou `RenderRequestWrapped`."""
    template_id = str(raw.get("template_id") or SUPPORTED_TEMPLATE_ID)
    paper_size: str | None = None
    pdf_standard: str | None = None
    theme_id: str | None = None
    custom_theme_typ: str | None = None
    fallback_to_default_theme = False

    if "payload" in raw and isinstance(raw["payload"], dict) and "document" in raw["payload"]:
        payload = raw["payload"]
        doc = payload["document"]
        opts = payload.get("options") if isinstance(payload.get("options"), dict) else {}
    elif "document" in raw and isinstance(raw["document"], dict):
        doc = raw["document"]
        opts = raw.get("options") if isinstance(raw.get("options"), dict) else {}
    else:
        doc = raw
        opts = raw.get("options") if isinstance(raw.get("options"), dict) else {}

    if isinstance(opts, dict):
        if opts.get("paper_size"):
            paper_size = str(opts["paper_size"])
        if opts.get("pdf_standard"):
            pdf_standard = str(opts["pdf_standard"])
        if isinstance(opts.get("theme_id"), str) and opts["theme_id"].strip():
            theme_id = opts["theme_id"].strip()
        if isinstance(opts.get("custom_theme_typ"), str) and opts["custom_theme_typ"].strip():
            custom_theme_typ = opts["custom_theme_typ"]
        if opts.get("fallback_to_default_theme"):
            fallback_to_default_theme = True

    if not isinstance(doc, dict):
        raise ValueError("JSON nao contem um objeto de documento valido.")

    if theme_id is None and isinstance(doc.get("metadata"), dict):
        meta_tid = doc["metadata"].get("theme_id")
        if isinstance(meta_tid, str) and meta_tid.strip():
            theme_id = meta_tid.strip()

    return template_id, doc, paper_size, pdf_standard, theme_id, custom_theme_typ, fallback_to_default_theme


def load_book_documents(input_path: Path) -> list[LoadedBookDocument]:
    """Carrega e ordena todos os arquivos `.json` de livro a partir de arquivo ou pasta."""
    if input_path.is_file():
        json_files = [input_path]
    elif input_path.is_dir():
        json_files = sorted(
            p
            for p in input_path.rglob("*.json")
            if p.is_file() and not any(part.startswith(".") for part in p.relative_to(input_path).parts)
        )
    else:
        raise FileNotFoundError(f"Caminho de entrada nao encontrado: {input_path}")

    if not json_files:
        raise FileNotFoundError(f"Nenhum arquivo .json encontrado em: {input_path}")

    loaded: list[LoadedBookDocument] = []
    for path in json_files:
        raw = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(raw, dict):
            continue
        template_id, doc, paper_size, pdf_standard, theme_id, custom_theme_typ, fallback_theme = (
            unwrap_document_payload(raw)
        )
        loaded.append(
            LoadedBookDocument(
                source_path=path,
                template_id=template_id,
                document=doc,
                paper_size=paper_size,
                pdf_standard=pdf_standard,
                theme_id=theme_id,
                custom_theme_typ=custom_theme_typ,
                fallback_to_default_theme=fallback_theme,
            )
        )

    loaded.sort(key=lambda item: item.sort_key())
    return loaded


AUTO_COVER_CANDIDATES = (
    "cover.png",
    "capa.png",
    "cover.jpg",
    "capa.jpg",
    "cover.jpeg",
    "capa.jpeg",
    "cover.webp",
    "capa.webp",
)


IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}


def _auto_detect_cover_image(search_dir: Path) -> Path | None:
    if not search_dir.is_dir():
        return None
    # 1) Nomes exatos preferenciais
    for candidate_name in AUTO_COVER_CANDIDATES:
        candidate = search_dir / candidate_name
        if candidate.exists() and candidate.is_file():
            return candidate.resolve()

    # 2) Qualquer imagem na pasta contendo "cover" ou "capa" no nome
    images = sorted(
        p for p in search_dir.iterdir()
        if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
    )
    for img in images:
        stem_lower = img.stem.lower()
        if "cover" in stem_lower or "capa" in stem_lower:
            return img.resolve()

    # 3) Se houver exatamente 1 imagem solta na pasta, usa-a como capa
    if len(images) == 1:
        return images[0].resolve()

    return None


def _apply_cover_override(docs: list[LoadedBookDocument], cover_path: Path | None) -> None:
    if cover_path is None:
        return
    resolved = cover_path.resolve()
    if not resolved.exists() or not resolved.is_file():
        raise FileNotFoundError(f"Arquivo de capa nao encontrado: {cover_path}")

    for item in docs:
        if item.mode in {"cover", "book"}:
            meta = item.document.setdefault("metadata", {})
            if isinstance(meta, dict):
                meta["cover_image_path"] = str(resolved)
                meta.pop("cover_image_url", None)
                meta.pop("cover_image_base64", None)


def _build_synthetic_toc_blocks(part_docs: list[LoadedBookDocument]) -> list[dict[str, Any]]:
    """Gera blocos estruturados de sumario a partir de todas as partes do livro."""
    chapters: dict[int, tuple[str, list[str]]] = {}
    order: list[int] = []

    for item in part_docs:
        meta = item.metadata
        ch_num = item.chapter_number
        ch_title = str(meta.get("chapter_title") or f"Capítulo {ch_num}").strip()
        pt_num = item.part_number
        pt_title = str(meta.get("part_title") or meta.get("title") or f"Parte {pt_num}").strip()
        reading_time = str(meta.get("reading_time") or "").strip()
        entry = f"**Parte {pt_num}** — {pt_title}" + (f" ({reading_time})" if reading_time else "")

        if ch_num not in chapters:
            chapters[ch_num] = (ch_title, [])
            order.append(ch_num)
        chapters[ch_num][1].append(entry)

    blocks: list[dict[str, Any]] = []
    for ch_num in order:
        ch_title, entries = chapters[ch_num]
        blocks.append({"type": "heading", "level": 1, "text": f"Capítulo {ch_num} — {ch_title}"})
        blocks.append({"type": "list", "items": entries})
    return blocks


def _bundle_frontmatter_into_cap1_part1(
    part_item: LoadedBookDocument,
    *,
    cover_doc: LoadedBookDocument | None,
    toc_doc: LoadedBookDocument | None,
    all_part_docs: list[LoadedBookDocument],
    cover_path: Path | None,
) -> dict[str, Any]:
    """Embute capa + sumario automaticamente no documento da Parte 1 do Capitulo 1."""
    doc = copy.deepcopy(part_item.document)
    meta = copy.deepcopy(doc.get("metadata", {})) if isinstance(doc.get("metadata"), dict) else {}

    frontmatter_keys = (
        "book_title",
        "subtitle",
        "author",
        "date",
        "edition",
        "level",
        "blurb",
        "bullets",
        "cover_image_path",
        "cover_image_file",
        "cover_image_base64",
        "cover_image_url",
        "cover_overlay_alpha",
    )

    if cover_doc is not None:
        c_meta = cover_doc.metadata
        for key in frontmatter_keys:
            if key in c_meta and c_meta[key] not in (None, ""):
                meta[key] = copy.deepcopy(c_meta[key])
        # Herda paleta/fontes da capa apenas se ausentes na parte
        for key, value in c_meta.items():
            if key not in meta and key not in {"mode", "title"}:
                meta[key] = copy.deepcopy(value)
        if c_meta.get("title"):
            meta["title"] = c_meta["title"]

    if not meta.get("title"):
        meta["title"] = meta.get("book_title") or "Sem título"
    elif meta.get("book_title") and cover_doc is None:
        # Garante que a capa exiba o titulo do livro e nao "Capitulo 1 - Parte 1"
        meta["title"] = meta["book_title"]

    if cover_path is not None:
        meta["cover_image_path"] = str(cover_path.resolve())
        meta.pop("cover_image_url", None)
        meta.pop("cover_image_base64", None)
    elif cover_doc is not None and meta.get("cover_image_path"):
        raw_cover = Path(str(meta["cover_image_path"]))
        if not raw_cover.is_absolute():
            candidate = (cover_doc.source_path.parent / raw_cover).resolve()
            if candidate.exists():
                meta["cover_image_path"] = str(candidate)

    # Inclui roteiro do Capitulo 1 na folha de rosto do capitulo
    ch1_parts = [
        {
            "part_number": p.metadata.get("part_number"),
            "part_title": p.metadata.get("part_title") or p.metadata.get("title") or "",
            "reading_time": p.metadata.get("reading_time") or "",
        }
        for p in all_part_docs
        if p.chapter_number == part_item.chapter_number
    ]
    if ch1_parts and not meta.get("chapter_parts"):
        meta["chapter_parts"] = ch1_parts

    meta["mode"] = "part"
    meta["include_cover"] = True
    meta["include_toc"] = True
    doc["metadata"] = meta

    if toc_doc is not None and isinstance(toc_doc.document.get("content"), list) and toc_doc.document["content"]:
        doc["toc_content"] = copy.deepcopy(toc_doc.document["content"])
    elif len(all_part_docs) > 1:
        doc["toc_content"] = _build_synthetic_toc_blocks(all_part_docs)
    else:
        doc["toc_content"] = []

    return doc


def _find_cap1_part1(part_docs: list[LoadedBookDocument]) -> LoadedBookDocument | None:
    return next(
        (d for d in part_docs if d.chapter_number == 1 and d.part_number == 1),
        None,
    )


def build_unified_book_document(
    docs: list[LoadedBookDocument],
    *,
    cover_path: Path | None = None,
) -> dict[str, Any]:
    """Combina capa + partes em um unico documento `mode='book'` para compilacao nativa Typst."""
    # Se ja houver um unico documento em mode="book", reaproveita diretamente
    book_docs = [d for d in docs if d.mode == "book"]
    if len(book_docs) == 1 and len(docs) == 1:
        single = copy.deepcopy(book_docs[0].document)
        if cover_path is not None:
            single.setdefault("metadata", {})["cover_image_path"] = str(cover_path.resolve())
        return single

    cover_doc = next((d for d in docs if d.mode == "cover"), None)
    part_docs = [d for d in docs if d.mode == "part"]
    fallback_doc = cover_doc or (part_docs[0] if part_docs else docs[0])

    unified_meta = copy.deepcopy(fallback_doc.metadata)
    # Complementa metadados visuais/autor a partir da primeira parte se faltarem na capa
    if part_docs:
        for key, value in part_docs[0].metadata.items():
            if key not in unified_meta and key not in {
                "mode",
                "chapter_number",
                "chapter_title",
                "part_number",
                "part_title",
                "part_summary",
                "reading_time",
            }:
                unified_meta[key] = copy.deepcopy(value)

    unified_meta["mode"] = "book"
    unified_meta.setdefault("include_cover", True)
    unified_meta.setdefault("include_toc", True)
    if not unified_meta.get("book_title"):
        unified_meta["book_title"] = unified_meta.get("title") or "Livro Tecnico"

    if cover_path is not None:
        unified_meta["cover_image_path"] = str(cover_path.resolve())
        unified_meta.pop("cover_image_url", None)
        unified_meta.pop("cover_image_base64", None)
    elif cover_doc is not None and unified_meta.get("cover_image_path"):
        raw_cover = Path(str(unified_meta["cover_image_path"]))
        if not raw_cover.is_absolute():
            candidate = (cover_doc.source_path.parent / raw_cover).resolve()
            if candidate.exists():
                unified_meta["cover_image_path"] = str(candidate)

    seen_chapters: set[int] = set()
    unified_parts: list[dict[str, Any]] = []
    for item in part_docs:
        p_meta = copy.deepcopy(item.metadata)
        ch_num = _int_or_none(p_meta.get("chapter_number"))
        if ch_num is not None:
            show_ch = ch_num not in seen_chapters
            seen_chapters.add(ch_num)
            p_meta["show_chapter_cover"] = show_ch
        unified_parts.append(
            {
                "metadata": p_meta,
                "content": copy.deepcopy(item.document.get("content", [])),
                "_asset_base_dir": str(item.source_path.parent),
            }
        )

    return {
        "metadata": unified_meta,
        "parts": unified_parts,
    }


def merge_pdf_files(pdf_paths: list[Path], output_path: Path) -> Path:
    """Mescla uma lista de PDFs em um unico arquivo usando `pypdf` ou `pikepdf`."""
    if not pdf_paths:
        raise ValueError("Nenhum PDF informado para mesclagem.")

    output_path.parent.mkdir(parents=True, exist_ok=True)

    try:
        from pypdf import PdfWriter  # type: ignore

        writer = PdfWriter()
        for pdf in pdf_paths:
            writer.append(str(pdf))
        with output_path.open("wb") as fh:
            writer.write(fh)
        writer.close()
        return output_path
    except ImportError:
        pass

    try:
        import pikepdf  # type: ignore

        merged = pikepdf.Pdf.new()
        for pdf in pdf_paths:
            with pikepdf.open(pdf) as src:
                merged.pages.extend(src.pages)
        merged.save(output_path)
        return output_path
    except ImportError as exc:
        raise RuntimeError(
            "Para usar --merge-pdfs, instale 'pypdf' (pip install pypdf) ou 'pikepdf'."
        ) from exc


def _resolve_book_title(docs: list[LoadedBookDocument], fallback: str) -> str:
    for item in docs:
        title = item.metadata.get("book_title") or item.metadata.get("title")
        if isinstance(title, str) and title.strip():
            return title.strip()
    return fallback


def build_book(
    input_path: Path,
    *,
    cover_path: Path | None = None,
    theme_id: str | None = None,
    theme_path: Path | None = None,
    fallback_to_default_theme: bool = False,
    output_dir: Path | None = None,
    paper_size: str | None = None,
    pdf_standard: str | None = None,
    with_parts: bool = False,
    parts_only: bool = False,
    unified_only: bool = False,
    merge_pdfs: bool = False,
    validate_only: bool = False,
    keep_jobs: bool = False,
    timeout_seconds: int | None = None,
    on_progress: Callable[[str], None] | None = None,
) -> BuildReport:
    """Executa validacao e compilacao de uma pasta, `.zip` ou `.json` de livro.

    Por padrao, salva os PDFs na propria pasta onde estao os JSONs (ou na pasta
    `<nome_do_zip>/` ao lado do `.zip`), gerando o livro completo unificado.
    Use `with_parts=True` ou `parts_only=True` para gerar tambem/apenas os PDFs
    separados na subpasta `partes/`.
    """
    if input_path.is_file() and input_path.suffix.lower() == ".zip":
        with tempfile.TemporaryDirectory(prefix="typst_book_zip_") as tmp_dir:
            tmp_root = Path(tmp_dir)
            with zipfile.ZipFile(input_path, "r") as zf:
                zf.extractall(tmp_root)
            default_zip_out = input_path.parent / _safe_pdf_filename_part(input_path.stem, "livro")
            return build_book(
                tmp_root,
                cover_path=cover_path,
                theme_id=theme_id,
                theme_path=theme_path,
                fallback_to_default_theme=fallback_to_default_theme,
                output_dir=output_dir or default_zip_out,
                paper_size=paper_size,
                pdf_standard=pdf_standard,
                with_parts=with_parts,
                parts_only=parts_only,
                unified_only=unified_only,
                merge_pdfs=merge_pdfs,
                validate_only=validate_only,
                keep_jobs=keep_jobs,
                timeout_seconds=timeout_seconds,
                on_progress=on_progress,
            )

    docs = load_book_documents(input_path)
    json_root_dir = Path(os.path.commonpath([d.source_path.parent.resolve() for d in docs]))

    # Precedencia de tema: --theme > options.custom_theme_typ > --theme-id > options.theme_id > theme.typ local
    book_custom_theme: str | None = None
    book_theme_id: str | None = theme_id
    book_fallback_theme = fallback_to_default_theme
    if theme_path is not None:
        resolved_theme = theme_path.resolve()
        if not resolved_theme.exists() or not resolved_theme.is_file():
            raise FileNotFoundError(f"Arquivo de tema customizado nao encontrado: {theme_path}")
        book_custom_theme = resolved_theme.read_text(encoding="utf-8")
        if on_progress:
            on_progress(f"[tema] Usando tema customizado: {resolved_theme.name}")
    else:
        for d in docs:
            if d.custom_theme_typ:
                book_custom_theme = d.custom_theme_typ
                book_fallback_theme = book_fallback_theme or d.fallback_to_default_theme
                if on_progress:
                    on_progress(f"[tema] Usando custom_theme_typ de {d.source_path.name}")
                break
        if book_custom_theme is None and book_theme_id is None:
            for d in docs:
                if d.theme_id:
                    book_theme_id = d.theme_id
                    book_fallback_theme = book_fallback_theme or d.fallback_to_default_theme
                    if on_progress:
                        on_progress(f"[tema] Usando theme_id '{book_theme_id}' de {d.source_path.name}")
                    break
        elif book_custom_theme is None and book_theme_id is not None and on_progress:
            on_progress(f"[tema] Usando theme_id: {book_theme_id}")

        if book_custom_theme is None and book_theme_id is None:
            local_theme = json_root_dir / "theme.typ"
            if local_theme.exists() and local_theme.is_file():
                book_custom_theme = local_theme.read_text(encoding="utf-8")
                if on_progress:
                    on_progress(f"[tema] Tema customizado detectado na pasta: {local_theme.name}")

    effective_cover = cover_path
    if effective_cover is None:
        search_dir = input_path if input_path.is_dir() else input_path.parent
        cover_doc = next((d for d in docs if d.mode in {"cover", "book"}), None)
        has_declared_cover = bool(
            cover_doc
            and (
                cover_doc.metadata.get("cover_image_path")
                or cover_doc.metadata.get("cover_image_base64")
                or cover_doc.metadata.get("cover_image_url")
            )
        )
        if not has_declared_cover:
            effective_cover = _auto_detect_cover_image(json_root_dir) or _auto_detect_cover_image(search_dir)

    _apply_cover_override(docs, effective_cover)
    if effective_cover is not None and on_progress:
        on_progress(f"[capa] Imagem de capa vinculada: {effective_cover.name}")

    book_title = _resolve_book_title(docs, fallback=input_path.stem or "Livro")
    safe_book_dir = _safe_pdf_filename_part(book_title, "Livro")
    target_dir = output_dir if output_dir is not None else json_root_dir
    parts_dir = target_dir / "partes"

    report = BuildReport(book_title=book_title, output_dir=target_dir)

    # 1. Validacao de todos os JSONs (incluindo ast.parse em blocos Python)
    for item in docs:
        report.validated_files += 1
        doc_warnings = validate_document(item.document)
        doc_warnings.extend(cover_usage_warnings(SUPPORTED_TEMPLATE_ID, item.document))
        for w in doc_warnings:
            report.warnings.append((item.source_path.name, w))

    if validate_only:
        return report

    target_dir.mkdir(parents=True, exist_ok=True)
    cleanup_job = not keep_jobs

    # Caso especial: arquivo .json unico que nao e mode="book"
    if input_path.is_file() and len(docs) == 1 and docs[0].mode != "book":
        item = docs[0]
        filename = _build_pdf_filename(item.document, item.source_path.stem)
        out_pdf = target_dir / filename
        if on_progress:
            on_progress(f"[1/1] Compilando {item.source_path.name}...")
        try:
            _, render_warnings = render_typst(
                item.template_id,
                item.document,
                pdf_standard or item.pdf_standard,
                paper_size=paper_size or item.paper_size,
                output_path=out_pdf,
                asset_base_dir=item.source_path.parent,
                cleanup_job=cleanup_job,
                timeout_seconds=timeout_seconds,
                theme_id=book_theme_id or item.theme_id,
                custom_theme_typ=item.custom_theme_typ or book_custom_theme,
                fallback_to_default_theme=book_fallback_theme or item.fallback_to_default_theme,
            )
            report.part_pdfs.append(out_pdf)
            existing = {w for name, w in report.warnings if name == item.source_path.name}
            for w in render_warnings:
                if w not in existing:
                    report.warnings.append((item.source_path.name, w))
        except Exception as exc:
            report.errors.append((item.source_path.name, str(exc)))
        return report

    # 2. Compilacao de partes individuais (quando solicitado via with_parts, parts_only ou merge_pdfs)
    # Quando existir Parte 1 do Capitulo 1, Capa e Sumario sao embutidos automaticamente nela.
    should_build_parts = (with_parts or parts_only or merge_pdfs) and not unified_only
    if merge_pdfs:
        should_build_parts = True
    if should_build_parts:
        parts_dir.mkdir(parents=True, exist_ok=True)
        cover_doc = next((d for d in docs if d.mode == "cover"), None)
        toc_doc = next((d for d in docs if d.mode == "toc"), None)
        part_docs = [d for d in docs if d.mode == "part"]
        cap1_part1 = _find_cap1_part1(part_docs)

        if cap1_part1 is not None:
            docs_to_compile = [d for d in docs if d.mode not in {"cover", "toc"}]
        else:
            docs_to_compile = list(docs)

        total_docs = len(docs_to_compile)
        for idx, item in enumerate(docs_to_compile, start=1):
            is_cap1_part1 = cap1_part1 is not None and item is cap1_part1
            if is_cap1_part1:
                doc_to_render = _bundle_frontmatter_into_cap1_part1(
                    item,
                    cover_doc=cover_doc,
                    toc_doc=toc_doc,
                    all_part_docs=part_docs,
                    cover_path=effective_cover,
                )
                label_extra = " (+ capa e sumário)"
            else:
                doc_to_render = item.document
                label_extra = ""

            if on_progress:
                on_progress(f"[{idx}/{total_docs}] Compilando {item.source_path.name}{label_extra}...")
            effective_paper = paper_size or item.paper_size
            effective_std = pdf_standard or item.pdf_standard
            filename = _build_pdf_filename(item.document, f"part_{idx:02d}")
            # Prefixo numerico para preservar ordem de leitura no explorador/NotebookLM
            ordered_name = f"{idx:02d} - {filename}"
            out_pdf = parts_dir / ordered_name
            try:
                _, render_warnings = render_typst(
                    item.template_id,
                    doc_to_render,
                    effective_std,
                    paper_size=effective_paper,
                    output_path=out_pdf,
                    asset_base_dir=item.source_path.parent,
                    cleanup_job=cleanup_job,
                    timeout_seconds=timeout_seconds,
                    theme_id=book_theme_id or item.theme_id,
                    custom_theme_typ=item.custom_theme_typ or book_custom_theme,
                    fallback_to_default_theme=book_fallback_theme or item.fallback_to_default_theme,
                )
                report.part_pdfs.append(out_pdf)
                # Evita duplicar warnings ja coletados na etapa de validacao
                existing = {w for name, w in report.warnings if name == item.source_path.name}
                for w in render_warnings:
                    if w not in existing:
                        report.warnings.append((item.source_path.name, w))
            except Exception as exc:
                report.errors.append((item.source_path.name, str(exc)))

    # 3. Compilacao do livro completo unificado (padrao, salvo --parts-only)
    if not parts_only and report.ok:
        unified_filename = f"{safe_book_dir} - Livro Completo.pdf"
        unified_out = target_dir / unified_filename

        if merge_pdfs:
            if on_progress:
                on_progress(f"[unificado] Mesclando {len(report.part_pdfs)} PDFs em {unified_filename}...")
            try:
                report.unified_pdf = merge_pdf_files(report.part_pdfs, unified_out)
            except Exception as exc:
                report.errors.append((unified_filename, str(exc)))
        else:
            unified_doc = build_unified_book_document(docs, cover_path=effective_cover)
            num_parts = len(unified_doc.get("parts", [])) if isinstance(unified_doc.get("parts"), list) else 0
            if on_progress:
                on_progress(f"[unificado] Compilando livro completo ({num_parts} partes) em {unified_filename}...")
            effective_paper = paper_size or docs[0].paper_size
            effective_std = pdf_standard or docs[0].pdf_standard
            base_dir = input_path if input_path.is_dir() else input_path.parent
            try:
                _, render_warnings = render_typst(
                    SUPPORTED_TEMPLATE_ID,
                    unified_doc,
                    effective_std,
                    paper_size=effective_paper,
                    output_path=unified_out,
                    asset_base_dir=base_dir,
                    cleanup_job=cleanup_job,
                    timeout_seconds=timeout_seconds,
                    theme_id=book_theme_id,
                    custom_theme_typ=book_custom_theme,
                    fallback_to_default_theme=book_fallback_theme,
                )
                report.unified_pdf = unified_out
                for w in render_warnings:
                    if not any(existing_w == w for _, existing_w in report.warnings):
                        report.warnings.append(("livro_unificado", w))
            except Exception as exc:
                report.errors.append((unified_filename, str(exc)))

    return report
