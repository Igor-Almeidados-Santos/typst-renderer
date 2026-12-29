# Contrato JSON Editorial (`livro_tecnico_v2`)

Este documento define o formato JSON consumido pelo **Typst Renderer** (tanto via CLI `build_book.py` quanto via API FastAPI) para gerar livros técnicos com acabamento editorial. Ele serve como especificação oficial para a **Habilidade de Criação de Livros** (Modo 1 — Fábrica de JSONs).

---

## 1. Estrutura de uma Pasta de Livro (para `build_book.py`)

```text
meu_livro/
  00_cover.json          # mode: "cover"
  cap01_parte1.json      # mode: "part", chapter_number: 1, part_number: 1
  cap01_parte2.json      # mode: "part", chapter_number: 1, part_number: 2
  ...
  cover.png              # opcional (referenciado em metadata.cover_image_path)
  diagrams/              # opcional (referenciado em blocks[].path)
    arquitetura.svg
```

O `build_book.py` ordena automaticamente os arquivos por `mode` (`cover` → `toc` → `part`) e por `(chapter_number, part_number)`, gerando:
1. **PDFs individuais por parte** em `dist/<Livro>/partes/` (prontos para NotebookLM / blocos de 60 min).
2. **Livro Completo Unificado** em `dist/<Livro>/<Livro> - Livro Completo.pdf` com **Capa + Sumário clicável real com números de página + Capítulos e Partes contínuos**.

---

## 2. Metadados (`metadata`)

### Campos editoriais

| Campo | Tipo | Uso |
| :--- | :--- | :--- |
| `book_title` | `string` | Título principal do livro (usado na capa, cabeçalhos e nome do PDF). |
| `title` | `string` | Título do documento (fallback de `book_title`). |
| `subtitle` | `string` | Subtítulo exibido na capa. |
| `author` | `string` | Nome do autor. |
| `date` | `string` | Ano/data de publicação. |
| `edition` | `string` | Badge superior na capa (ex.: `"Edição 1"`). |
| `level` | `string` | Badge opcional de nível na capa (ex.: `"Nível N2 • Intermediário"`). |
| `mode` | `string` | `"cover"`, `"toc"`, `"part"` ou `"book"`. |
| `blurb` | `string` | Parágrafo "Sobre este livro" na capa. |
| `bullets` | `list[string]` | Lista de destaques na capa. |
| `chapter_number` | `int` | Número do capítulo (no `mode: "part"`). |
| `chapter_title` | `string` | Título do capítulo. |
| `chapter_summary` | `string` | Resumo exibido na folha de rosto do capítulo (`part_number == 1`). |
| `learning_objectives` | `list[string]` | Objetivos de aprendizagem na folha de rosto do capítulo. |
| `part_number` | `int` | Número da parte dentro do capítulo. |
| `part_title` | `string` | Título da parte. |
| `part_summary` | `string` | Resumo exibido na abertura da parte. |
| `reading_time` | `string` | Badge opcional de duração (ex.: `"~60 min"`). |
| `show_part_outline` | `bool` | Exibe mini-sumário `"Nesta parte"` no modo `part` (padrão: `true`). |
| `heading_numbering` | `string \| null` | Controle opcional de numeração automática de headings (padrão: `null` / sem numeração duplicada). |
| `cover_overlay_alpha` | `int` | Opacidade `0..255` do overlay escuro sobre a imagem de capa (padrão: `185`; `0` desativa overlay). |
| `cover_image_path` | `string` | Caminho local relativo à pasta do livro (ex.: `"cover.png"`). |
| `cover_image_base64` | `string` | Imagem de capa em base64 (PNG/JPG/WEBP). |
| `cover_image_url` | `string` | URL pública HTTPS (validada contra SSRF). |

### Paleta e Tipografia

Aceita strings hex `#RRGGBB` (convertidas automaticamente para RGB):
- Marca: `brand_primary`, `brand_secondary`, `brand_accent`, `brand_ink`, `brand_muted`, `brand_line`, `brand_paper`, `brand_tint`
- Semânticas: `color_body`, `color_heading`, `color_heading_muted`, `color_heading_rule`, `color_code_bg`, `color_code_text`, `color_code_border`, `color_code_header_bg`, `color_code_header_text`, `color_table_header_bg`, `color_table_header_text`, `color_table_body_bg`, `color_table_body_text`
- Fontes padrão empacotadas (`templates/fonts/`):
  - `font_title` / `font_heading`: `"IBM Plex Sans"`
  - `font_body`: `"IBM Plex Serif"`
  - `font_mono`: `"IBM Plex Mono"`

### Opções de página e tema (`options`)

- `paper_size`: `"A4"` (padrão), `"A5"`, `"letter"`, `"6x9"`, `"trade"`, `"royal"`.
- `pdf_standard`: opcional (ex.: `"1.7"`, `"a-2b"`).
- `theme_id`: seleciona um dos **15 temas editoriais prontos** em `templates/livro_tecnico_v2/themes/<theme_id>.typ` (100% dinâmicos via `palette(meta)` e `paper-dims(options)`). Consulte a lista ativa em `GET /themes` ou `python3 build_book.py --list-themes`:
  - **Tecnologia (10):** `tech_01_swiss_blueprint`, `tech_02_terminal_manual`, `tech_03_code_atelier`, `tech_04_academic_monograph`, `tech_05_field_handbook`, `tech_06_systems_dossier`, `tech_07_cyber_warroom`, `tech_08_data_lab`, `tech_09_product_studio`, `tech_10_dev_cookbook`.
  - **Geral / Multitemático (5):** `gen_01_classic_literary`, `gen_02_executive_brief`, `gen_03_chronicle_archive`, `gen_04_practical_atlas`, `gen_05_mythic_codex`.
- `custom_theme_typ`: código-fonte Typst completo opcional (máx. 64 KB, validado por scanner de segurança e compilado em sandbox `--root`). Quando informado, sobrescreve `theme_id`.
- `fallback_to_default_theme`: `bool` (padrão `false`). Se `true` e `custom_theme_typ` ou `theme_id` falhar, compila com o `theme.typ` padrão retornando `X-Theme-Fallback: true` e `X-Theme-Error`.

---

## 3. Formatação Inline Suportada

Em `paragraph`, `list`, `callout`, `checklist`, `quote` e células de `table`, você pode usar markdown inline leve:
- `**negrito**`
- `*itálico*`
- `***negrito e itálico***`
- `` `código inline` `` (renderizado com badge monoespaçado suave)

---

## 4. Blocos de Conteúdo (`content`)

### `heading`
```json
{ "type": "heading", "level": 1, "text": "0.1 Visão geral desta parte" }
```

### `paragraph`
```json
{ "type": "paragraph", "text": "Use **modelos mentais** e valide `Pydantic` na borda." }
```

### `list`
Suporta listas com marcadores, ordenadas (`ordered: true`) ou itens `{title, text}`:
```json
{
  "type": "list",
  "ordered": false,
  "items": [
    "**Clareza:** cada módulo tem uma responsabilidade.",
    { "title": "Isolamento", "text": "Regras puras sem depender do framework." }
  ]
}
```

### `callout` (Caixas Didáticas)
Tipos (`kind`) suportados:
- `problema` — Problema real
- `modelo_mental` — Modelo mental
- `erro_comum` — Erro comum
- `boa_pratica` / `dica` — Boa prática / Dica prática
- `checklist` — Checklist profissional (renderiza caixas `☐`)
- `estudo_de_caso` — Estudo de caso
- `arquitetura` — Arquitetura & fluxo
- `atencao` / `alerta` — Atenção
- `conexao` — Conexão com a próxima parte
- `nota` — Nota editorial

```json
{
  "type": "callout",
  "kind": "modelo_mental",
  "title": "A fronteira como alfândega",
  "text": "Nada entra no domínio sem validação estrita.",
  "items": ["Item opcional 1", "Item opcional 2"]
}
```

### `checklist` e `key_takeaways`
Atalhos semânticos dedicados:
```json
{
  "type": "checklist",
  "title": "Checklist profissional",
  "items": ["Validou todos os payloads?", "Testou com pytest?"]
}
```

### `code`
Suporta syntax highlighting para `python`, `javascript`/`typescript`, `sql`, `bash`, `dockerfile`, `yaml`, `json`, `go`, `rust` e genérico.
Blocos `python` passam por `ast.parse` e blocos `json` por `json.loads` automaticamente (use `"skip_syntax_check": true` apenas para trechos propositalmente incompletos).

```json
{
  "type": "code",
  "lang": "python",
  "title": "app/service.py",
  "caption": "Função pura de validação.",
  "highlight_lines": [2],
  "content": "def validar(x: int) -> int:\n    return x * 2"
}
```

### `image` / `diagram`
Aceita **SVG inline (`svg`)**, caminho local (`path`), `base64` ou `url`:
```json
{
  "type": "diagram",
  "caption": "Fluxo arquitetural entre camadas",
  "width": "95%",
  "frame": true,
  "svg": "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 400 100\">...</svg>"
}
```

### `table`
Renderizada no estilo *booktabs* (zebra striping, cabeçalho repetível em quebras de página e formatação inline nas células):
```json
{
  "type": "table",
  "caption": "Comparativo",
  "columns": ["Camada", "Papel"],
  "rows": [
    ["**Router**", "Entrada HTTP e `status_code`"]
  ]
}
```

### `quote`, `divider` e `pagebreak`
```json
{ "type": "quote", "text": "A simplicidade é pré-requisito para a confiabilidade.", "author": "Edsger W. Dijkstra" }
{ "type": "divider" }
{ "type": "pagebreak" }
```

---

## 5. Espinha Didática Recomendada (Blocos de 60 min)

Para máxima qualidade didática em cada parte (`capXX_parteY.json`):
1. `heading` — **0.1 Visão geral desta parte** + `paragraph`
2. `callout` (`kind: "problema"`) — Problema real de produção
3. `heading` — Fundamentação teórica + `paragraph` / `table`
4. `callout` (`kind: "modelo_mental"`) — Modelo mental consolidado
5. `diagram` (SVG vetorial inline) — Arquitetura / fluxo conceitual
6. `code` (com `title` e `highlight_lines`) — Exemplo comentado executável
7. `callout` (`kind: "estudo_de_caso"`) — Estudo de caso prático
8. `callout` (`kind: "erro_comum"`) — Erros comuns e armadilhas
9. `callout` (`kind: "boa_pratica"`) — Boas práticas de produção
10. `callout` (`kind: "checklist"`) — Checklist profissional (`☐`)
11. `callout` (`kind: "conexao"`) — Conexão com a próxima parte
