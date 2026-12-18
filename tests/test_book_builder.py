from __future__ import annotations

import json
import zipfile
from pathlib import Path
from types import SimpleNamespace

import pytest

from app.book_builder import build_book, build_unified_book_document, load_book_documents
from build_book import main as cli_main

DEMO_BOOK_DIR = Path(__file__).resolve().parent.parent / "examples" / "demo_livro"


def _make_valid_one_page_pdf(path: Path) -> None:
    """Cria um PDF real valido de 1 pagina usando pikepdf ou pypdf para testes de merge."""
    try:
        import pikepdf

        pdf = pikepdf.Pdf.new()
        pdf.add_blank_page(page_size=(595, 842))
        pdf.save(path)
        return
    except ImportError:
        pass

    from pypdf import PdfWriter

    writer = PdfWriter()
    writer.add_blank_page(width=595, height=842)
    with path.open("wb") as fh:
        writer.write(fh)


def test_demo_book_loads_in_order_and_validates_cleanly():
    docs = load_book_documents(DEMO_BOOK_DIR)
    assert len(docs) == 3
    assert [d.mode for d in docs] == ["cover", "part", "part"]
    assert [(d.chapter_number, d.part_number) for d in docs[1:]] == [(1, 1), (1, 2)]

    exit_code = cli_main([str(DEMO_BOOK_DIR), "--validate-only", "--strict"])
    assert exit_code == 0


def test_build_unified_book_document_marks_chapter_cover_once():
    docs = load_book_documents(DEMO_BOOK_DIR)
    unified = build_unified_book_document(docs)

    assert unified["metadata"]["mode"] == "book"
    assert unified["metadata"]["include_cover"] is True
    assert unified["metadata"]["include_toc"] is True
    assert len(unified["parts"]) == 2
    assert unified["parts"][0]["metadata"]["show_chapter_cover"] is True
    assert unified["parts"][1]["metadata"]["show_chapter_cover"] is False


def test_cli_default_creates_unified_book_in_json_folder_and_with_parts_creates_partes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
):
    book_dir = tmp_path / "pasta_livro"
    book_dir.mkdir()
    for file in sorted(DEMO_BOOK_DIR.glob("*.json")):
        (book_dir / file.name).write_text(file.read_text(encoding="utf-8"), encoding="utf-8")

    modes_compiled: list[str] = []

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        data = json.loads((Path(cwd) / "input.json").read_text(encoding="utf-8"))
        modes_compiled.append(data["metadata"]["mode"])
        _make_valid_one_page_pdf(Path(cwd) / "output.pdf")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    # Padrao: cria apenas o livro completo na propria pasta dos JSONs
    report = build_book(book_dir, paper_size="6x9")
    assert report.ok
    assert report.warnings == []
    assert report.part_pdfs == []
    assert report.unified_pdf is not None and report.unified_pdf.exists()
    assert report.unified_pdf.parent == book_dir
    assert modes_compiled == ["book"]

    # Quando solicitado (--with-parts): cria livro completo + partes em <pasta>/partes/
    # Capa e Sumario sao embutidos automaticamente na Parte 1 do Capitulo 1 (2 PDFs em partes/)
    modes_compiled.clear()
    report_with_parts = build_book(book_dir, with_parts=True, paper_size="6x9")
    assert report_with_parts.ok
    assert len(report_with_parts.part_pdfs) == 2
    assert all(p.parent == book_dir / "partes" for p in report_with_parts.part_pdfs)
    assert "Capitulo 01 - Parte 1.pdf" in report_with_parts.part_pdfs[0].name
    assert "Capitulo 01 - Parte 2.pdf" in report_with_parts.part_pdfs[1].name
    assert report_with_parts.unified_pdf is not None and report_with_parts.unified_pdf.parent == book_dir
    assert modes_compiled == ["part", "part", "book"]


def test_cli_supports_zip_input_and_pdf_merge(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    zip_path = tmp_path / "meu_livro.zip"
    with zipfile.ZipFile(zip_path, "w") as zf:
        for file in sorted(DEMO_BOOK_DIR.glob("*.json")):
            zf.write(file, arcname=file.name)

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        _make_valid_one_page_pdf(Path(cwd) / "output.pdf")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    out_dir = tmp_path / "dist_merged"
    report = build_book(zip_path, output_dir=out_dir, merge_pdfs=True)

    assert report.ok
    assert len(report.part_pdfs) == 2
    assert report.unified_pdf is not None and report.unified_pdf.exists()

    # Confirma que o PDF mesclado tem 2 paginas (1 de cada PDF compilado: Cap1P1+capa/toc + Cap1P2)
    import pikepdf

    with pikepdf.open(report.unified_pdf) as merged:
        assert len(merged.pages) == 2


def test_cli_cover_flag_and_auto_detect_cover_in_folder(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    book_dir = tmp_path / "meu_livro"
    book_dir.mkdir()
    for file in sorted(DEMO_BOOK_DIR.glob("*.json")):
        (book_dir / file.name).write_text(file.read_text(encoding="utf-8"), encoding="utf-8")

    # Cria PNG minimo valido fora da pasta (para testar --cover)
    external_cover = tmp_path / "capa_externa.png"
    external_cover.write_bytes(b"\x89PNG\r\n\x1a\n" + b"\x00" * 32)

    seen_covers: list[tuple[str, bool, str | None, bool]] = []

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        data = json.loads((Path(cwd) / "input.json").read_text(encoding="utf-8"))
        mode = data["metadata"]["mode"]
        inc_cover = bool(data["metadata"].get("include_cover", False))
        cover_name = data["metadata"].get("cover_image_path")
        cover_copied = bool(cover_name and (Path(cwd) / cover_name).exists())
        seen_covers.append((mode, inc_cover, cover_name, cover_copied))
        _make_valid_one_page_pdf(Path(cwd) / "output.pdf")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    # 1) Usando --cover explicito via CLI (capa embutida na Parte 1 do Cap 1 e no Livro Completo)
    code = cli_main([str(book_dir), "--cover", str(external_cover), "--with-parts"])
    assert code == 0
    assert ("part", True, "cover.png", True) in seen_covers
    assert ("book", True, "cover.png", True) in seen_covers

    # 2) Auto-deteccao de capa.png dentro da pasta (sem passar --cover)
    seen_covers.clear()
    (book_dir / "capa.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"\x00" * 32)
    code2 = cli_main([str(book_dir), "--with-parts"])
    assert code2 == 0
    assert ("part", True, "cover.png", True) in seen_covers
    assert ("book", True, "cover.png", True) in seen_covers


def test_parts_only_embeds_cover_and_toc_into_cap1_part1_with_real_typst(tmp_path: Path):
    import shutil
    import subprocess

    if shutil.which("typst") is None:
        pytest.skip("typst CLI nao disponivel")

    book_dir = tmp_path / "livro_partes"
    book_dir.mkdir()
    for file in sorted(DEMO_BOOK_DIR.glob("*.json")):
        (book_dir / file.name).write_text(file.read_text(encoding="utf-8"), encoding="utf-8")

    # Adiciona um 01_toc.json explicito para testar inclusao no PDF da Parte 1 do Cap 1
    toc_doc = {
        "metadata": {
            "book_title": "Arquitetura Prática com FastAPI e PostgreSQL",
            "author": "Almeida",
            "mode": "toc",
        },
        "content": [
            {"type": "heading", "level": 1, "text": "Capítulo 1 — Fundamentos"},
            {"type": "list", "items": ["Parte 1 — Visão Geral", "Parte 2 — Persistência"]},
        ],
    }
    (book_dir / "01_toc.json").write_text(json.dumps(toc_doc), encoding="utf-8")

    report = build_book(book_dir, parts_only=True)
    assert report.ok, f"Erros: {report.errors}"
    assert report.unified_pdf is None
    assert len(report.part_pdfs) == 2
    assert "Capitulo 01 - Parte 1.pdf" in report.part_pdfs[0].name
    assert "Capitulo 01 - Parte 2.pdf" in report.part_pdfs[1].name

    if shutil.which("pdftotext"):
        txt_p1 = subprocess.check_output(["pdftotext", str(report.part_pdfs[0]), "-"], text=True)
        txt_p2 = subprocess.check_output(["pdftotext", str(report.part_pdfs[1]), "-"], text=True)

        # Parte 1 do Cap 1 contem Capa + Sumario + Conteudo da Parte 1
        assert "SOBRE ESTE LIVRO" in txt_p1
        assert "Sumário" in txt_p1
        assert "Capítulo 1 — Fundamentos" in txt_p1
        assert "0.1 Visão geral desta parte" in txt_p1

        # Parte 2 NAO repete Capa nem Sumario
        assert "SOBRE ESTE LIVRO" not in txt_p2
        assert "Transações e índices compostos" in txt_p2


def test_unified_only_works_for_large_folder_without_cover_json(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    book_dir = tmp_path / "livro_grande"
    book_dir.mkdir()
    (book_dir / "capa.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"\x00" * 32)

    # 20 partes (4 capitulos x 5 partes) sem arquivo 00_cover.json
    for ch in range(1, 5):
        for pt in range(1, 6):
            part_doc = {
                "metadata": {
                    "book_title": "Engenharia de Software",
                    "author": "Almeida",
                    "mode": "part",
                    "chapter_number": ch,
                    "chapter_title": f"Capitulo {ch}",
                    "part_number": pt,
                    "part_title": f"Parte {pt}",
                },
                "content": [{"type": "paragraph", "text": f"Conteudo C{ch}P{pt}."}],
            }
            (book_dir / f"cap{ch:02d}_parte{pt}.json").write_text(json.dumps(part_doc), encoding="utf-8")

    compiled: list[dict] = []

    def fake_run(cmd, cwd, capture_output, text, check, timeout):
        data = json.loads((Path(cwd) / "input.json").read_text(encoding="utf-8"))
        compiled.append({"mode": data["metadata"]["mode"], "parts": len(data.get("parts", [])), "cover": data["metadata"].get("cover_image_path"), "timeout": timeout})
        _make_valid_one_page_pdf(Path(cwd) / "output.pdf")
        return SimpleNamespace(returncode=0, stdout="", stderr="")

    monkeypatch.setattr("app.renderer.subprocess.run", fake_run)
    monkeypatch.setattr("app.renderer.JOBS_DIR", tmp_path / "jobs")
    monkeypatch.setattr("app.renderer.STORAGE_DIR", tmp_path / "storage")

    report = build_book(book_dir, output_dir=tmp_path / "dist_big", unified_only=True)
    assert report.ok
    assert report.part_pdfs == []
    assert report.unified_pdf is not None and report.unified_pdf.exists()
    assert len(compiled) == 1
    assert compiled[0]["mode"] == "book"
    assert compiled[0]["parts"] == 20
    assert compiled[0]["cover"] == "cover.png"
    assert compiled[0]["timeout"] == 160


