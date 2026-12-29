#!/usr/bin/env python3
"""CLI local para validar e compilar livros em lote com o Typst Renderer.

Exemplos:
    python build_book.py ./pasta_do_livro                      # cria o livro completo na propria pasta
    python build_book.py ./pasta_do_livro --with-parts         # cria o livro completo + PDFs separados em partes/
    python build_book.py ./pasta_do_livro --parts-only         # cria apenas os PDFs separados em partes/
    python build_book.py ./pasta_do_livro --cover ./capa.png   # informa a capa PNG explicitamente
    python build_book.py meu_livro.zip --paper-size 6x9
    python build_book.py pasta_do_livro/ --validate-only --strict
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from app.book_builder import build_book
from app.renderer import SUPPORTED_PAPER_SIZES, list_themes


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="build_book.py",
        description="Valida e compila JSONs de livro (pasta, .zip ou .json) em PDFs individuais e livro unificado.",
    )
    parser.add_argument(
        "input_path",
        nargs="?",
        type=Path,
        default=None,
        help="Pasta do livro com arquivos .json, arquivo .zip ou unico .json.",
    )
    parser.add_argument(
        "--list-themes",
        action="store_true",
        help="Lista os identificadores de temas editoriais disponiveis e encerra.",
    )
    parser.add_argument(
        "-c",
        "--cover",
        type=Path,
        default=None,
        help="Caminho local da imagem de capa (PNG/JPG/WEBP). Se omitido, detecta capa.png/cover.png na pasta.",
    )
    parser.add_argument(
        "--theme-id",
        default=None,
        help="Identificador de tema embutido (ex.: tech_06_systems_dossier, gen_01_classic_literary).",
    )
    parser.add_argument(
        "--theme",
        type=Path,
        default=None,
        help="Caminho de um arquivo theme.typ customizado (sobrescreve --theme-id).",
    )
    parser.add_argument(
        "--fallback-theme",
        action="store_true",
        help="Recompila com o theme.typ padrao caso o tema customizado falhe.",
    )
    parser.add_argument(
        "-o",
        "--output-dir",
        type=Path,
        default=None,
        help="Diretorio de saida (padrao: a propria pasta onde estao os arquivos .json).",
    )
    parser.add_argument(
        "--paper-size",
        choices=sorted(SUPPORTED_PAPER_SIZES),
        default=None,
        help="Sobrescreve o tamanho da pagina (a4, a5, letter, 6x9, trade, royal).",
    )
    parser.add_argument(
        "--pdf-standard",
        default=None,
        help="Padrao PDF opcional repassado ao Typst (ex.: 1.7, a-2b).",
    )
    mode_group = parser.add_mutually_exclusive_group()
    mode_group.add_argument(
        "--with-parts",
        action="store_true",
        help="Alem do livro completo, gera tambem os PDFs separados de cada parte em <pasta>/partes/.",
    )
    mode_group.add_argument(
        "--parts-only",
        action="store_true",
        help="Compila apenas os PDFs individuais das partes em <pasta>/partes/ (sem livro unificado).",
    )
    mode_group.add_argument(
        "--unified-only",
        action="store_true",
        help="Compila apenas o PDF completo unificado (comportamento padrao).",
    )
    parser.add_argument(
        "--merge-pdfs",
        action="store_true",
        help="Gera o livro unificado mesclando os PDFs individuais via pypdf/pikepdf em vez de compilacao nativa Typst.",
    )
    parser.add_argument(
        "--validate-only",
        action="store_true",
        help="Apenas valida schema, contraste e sintaxe Python/JSON dos blocos code sem executar o Typst.",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Retorna codigo de saida 1 se houver qualquer warning de validacao.",
    )
    parser.add_argument(
        "--keep-jobs",
        action="store_true",
        help="Mantem diretorios temporarios em jobs/<uuid>/ mesmo em caso de sucesso.",
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=None,
        help="Timeout maximo em segundos por compilacao Typst (no modo livro escala automaticamente).",
    )
    return parser.parse_args(argv)


def _format_size(path: Path) -> str:
    try:
        size = path.stat().st_size
    except OSError:
        return "arquivo nao encontrado no disco!"
    if size >= 1024 * 1024:
        return f"{size / (1024 * 1024):.2f} MB"
    return f"{size / 1024:.1f} KB"


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    if args.list_themes:
        themes = list_themes()
        print(f"Temas editoriais disponiveis ({len(themes)}):")
        for tid in themes:
            print(f"  - {tid}")
        return 0

    if args.input_path is None:
        print("[ERRO] Informe input_path (pasta de JSONs, .zip ou .json) ou use --list-themes.", file=sys.stderr)
        return 2

    try:
        report = build_book(
            args.input_path,
            cover_path=args.cover,
            theme_id=args.theme_id,
            theme_path=args.theme,
            fallback_to_default_theme=args.fallback_theme,
            output_dir=args.output_dir,
            paper_size=args.paper_size,
            pdf_standard=args.pdf_standard,
            with_parts=args.with_parts,
            parts_only=args.parts_only,
            unified_only=args.unified_only,
            merge_pdfs=args.merge_pdfs,
            validate_only=args.validate_only,
            keep_jobs=args.keep_jobs,
            timeout_seconds=args.timeout,
            on_progress=print,
        )
    except Exception as exc:
        print(f"[ERRO] {exc}", file=sys.stderr)
        return 1

    print(f"Livro: {report.book_title}")
    print(f"Arquivos validados: {report.validated_files}")

    if report.part_pdfs:
        print(f"PDFs de partes ({len(report.part_pdfs)}):")
        for pdf in report.part_pdfs:
            print(f"  - {pdf} ({_format_size(pdf)})")

    if report.unified_pdf:
        print(f"Livro completo unificado:\n  - {report.unified_pdf} ({_format_size(report.unified_pdf)})")

    if report.warnings:
        print(f"\nAvisos ({len(report.warnings)}):")
        for source, message in report.warnings:
            print(f"  [WARN] {source}: {message}")

    if report.errors:
        print(f"\nErros ({len(report.errors)}):", file=sys.stderr)
        for source, message in report.errors:
            print(f"  [ERRO] {source}: {message}", file=sys.stderr)
        return 1

    if args.strict and report.warnings:
        print("\nFalha em modo --strict devido a avisos encontrados.", file=sys.stderr)
        return 1

    print("\nConcluido com sucesso.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
