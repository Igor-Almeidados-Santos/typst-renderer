# Typst Renderer

Motor editorial em **Python + Typst** para compilar livros técnicos em PDF de alta qualidade a partir de arquivos JSON estruturados — com **CLI local em lote** (sem precisar de ngrok) e **API HTTP FastAPI** opcional e segura.

## Principais Recursos

- **CLI Local em Lote (`build_book.py`)**: consome uma pasta de JSONs (ou um `.zip` exportado do chat) e gera:
  - PDFs individuais por parte em `dist/<Livro>/partes/` (ideais para estudo em blocos de 60 min / NotebookLM).
  - PDF completo unificado (`<Livro> - Livro Completo.pdf`) em uma única compilação Typst nativa (`mode: "book"`) com **sumário clicável real e paginação contínua** — ou via mesclagem de PDFs (`--merge-pdfs` com `pypdf`/`pikepdf`).
- **Tipografia Editorial Empacotada (`templates/fonts/`)**:
  - **IBM Plex Sans** (títulos, headings, tabelas, badges, cabeçalhos)
  - **IBM Plex Serif** (corpo de texto para leitura longa)
  - **IBM Plex Mono** (código e código inline)
  - Passadas automaticamente via `--font-path templates/fonts` (zero dependência de fontes do SO).
- **Template Editorial `livro_tecnico_v2`**:
  - Português do Brasil (`lang: "pt"`, `region: "br"`, hifenização ativa) e paginação moderna (`context counter(page).display()`).
  - Tamanhos de página reais: `A4`, `A5`, `letter`, `6x9`, `trade`, `royal`.
  - Formatação inline (`**negrito**`, `*itálico*`, `` `código inline` ``).
  - Blocos ricos: `heading`, `paragraph`, `list` (incluindo listas ordenadas), `code` (com título/arquivo, destaque de linhas e syntax highlighting em Python, JS/TS, SQL, Bash, Dockerfile, YAML, JSON, Go e Rust), `table` (estilo *booktabs* com zebra striping e cabeçalho repetível), `callout` (`problema`, `modelo_mental`, `erro_comum`, `boa_pratica`, `checklist`, `estudo_de_caso`, `arquitetura`, `atencao`, `conexao`, `nota`), `diagram`/`image` (suporta **SVG vetorial inline no JSON**, arquivo local, base64 e URL), `quote`, `checklist`, `key_takeaways`, `divider` e `pagebreak`.
- **Qualidade, Higiene e Segurança**:
  - Validação automática de schema, contraste mínimo (WCAG AA) e **sintaxe de código Python (`ast.parse`) e JSON (`json.loads`)** antes da compilação.
  - Limpeza automática de `jobs/<uuid>/` em compilações bem-sucedidas (preserva a pasta apenas em caso de erro para debug).
  - Carregamento automático de `.env` (`app/config.py`).
  - API FastAPI com bind padrão em `127.0.0.1`, autenticação opcional por `X-API-Key` e proteção **anti-SSRF** ao baixar URLs externas.

---

## Estrutura do Projeto

```text
app/
  book_builder.py     # Pipeline em lote (partes individuais + livro unificado + merge PDF)
  config.py           # Carregamento centralizado de .env e variaveis de ambiente
  image_provider.py   # Provedores de capa (OpenAI /v1/images/generations, HTTP, procedural local)
  image_service.py    # Orquestracao e fallback de geracao de capa
  main.py             # API FastAPI local (opcional)
  models.py           # Schemas Pydantic
  renderer.py         # Normalizacao editorial, syntax highlighting, midia e chamada ao Typst
  security.py         # Protecao anti-SSRF e verificacao de X-API-Key
  validator.py        # Validacao estrutural, contraste WCAG e ast.parse / json.loads
docs/
  BOOK_SCHEMA.md      # Contrato JSON completo para a Habilidade de Criacao de Livros
examples/
  demo_livro/         # Livro de demonstracao completo (capa + 2 partes + diagrama SVG)
templates/
  fonts/              # Fontes IBM Plex Sans / Serif / Mono empacotadas
  livro_tecnico_v2/
    main.typ
    helpers.typ
    theme.typ
    themes/           # 15 temas editoriais prontos (10 tecnologia + 5 gerais)
tests/                # Suite pytest automatizada
build_book.py         # CLI local de compilacao
.env.example          # Modelo de variaveis de ambiente
```

---

## Pré-requisitos e Instalação

1. **Python 3.10+**
2. **Typst CLI** instalado e disponível no `PATH` (ou configurado via `TYPST_BIN` no `.env`).

```bash
python3 -m venv .venv
source .venv/bin/activate   # No Windows PowerShell: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
cp .env.example .env
```

---

## Uso 1 — CLI Local (Modo Recomendado)

Ideal para consumir os arquivos `.json` (ou `.zip`) gerados pela habilidade editorial sem precisar subir servidor ou ngrok.

### Validar um livro (sem rodar Typst)
```bash
python3 build_book.py examples/demo_livro/ --validate-only --strict
```

### Compilar na própria pasta dos JSONs
```bash
# Gera o Livro Completo diretamente dentro de ./pasta_do_livro/ (auto-detecta capa.png ou cover.png)
python3 build_book.py ./pasta_do_livro

# Gera o Livro Completo + PDFs separados de cada parte em ./pasta_do_livro/partes/
python3 build_book.py ./pasta_do_livro --with-parts

# Informando a capa PNG de outro caminho (sem precisar de uvicorn nem curl)
python3 build_book.py ./pasta_do_livro --cover ./capa.png
```

Saída gerada diretamente dentro da pasta dos JSONs:
- `<Livro> - Livro Completo.pdf` *(compilado nativamente com capa + sumário clicável real + paginação contínua)*
- `partes/01 - ... - Capitulo 01 - Parte 1.pdf` *(inclui automaticamente Capa + Sumário + Parte 1 do Cap 1)*, `02 - ... - Capitulo 01 - Parte 2.pdf`, ... *(criados quando você passar `--with-parts` ou `--parts-only`)*

### Opções úteis do CLI
```bash
# Compilar direto de um .zip exportado do chat em formato 6x9 (livro técnico)
python3 build_book.py meu_livro.zip --paper-size 6x9

# Gerar livro completo + partes individuais (ex.: para NotebookLM)
python3 build_book.py pasta_do_livro/ --with-parts

# Gerar apenas os PDFs separados das partes em pasta_do_livro/partes/
python3 build_book.py pasta_do_livro/ --parts-only

# Salvar em outra pasta específica em vez da pasta dos JSONs
python3 build_book.py examples/demo_livro/ -o dist/demo

# Unificar mesclando os PDFs individuais via pypdf/pikepdf
python3 build_book.py pasta_do_livro/ --merge-pdfs

# Selecionar um dos 15 temas editoriais embutidos (ex.: tech_06_systems_dossier, gen_01_classic_literary)
python3 build_book.py pasta_do_livro/ --theme-id tech_06_systems_dossier

# Listar todos os 15 temas editoriais disponíveis
python3 build_book.py --list-themes

# Usar um arquivo theme.typ customizado (sobrescreve options.theme_id)
python3 build_book.py pasta_do_livro/ --theme ./meu_tema.typ

# Preservar jobs/<uuid>/ mesmo em sucesso (debug de template)
python3 build_book.py pasta_do_livro/ --keep-jobs
```

---

## Uso 2 — API FastAPI Local (Opcional)

Por padrão, a API sobe em `127.0.0.1:8000` (local apenas). Se definir `API_KEY` no `.env`, todos os endpoints `POST` exigirão o header `X-API-Key`.

```bash
python3 -m app.main
# ou:
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```

Endpoints disponíveis:
- `GET /health`
- `GET /templates`
- `POST /render-pdf`
- `POST /render-pdf-wrapped`
- `POST /upload-cover`
- `POST /generate-cover-image`
- `GET /files/{nome}` e `GET /assets/{nome}`
- Documentação interativa em `http://127.0.0.1:8000/docs`

---

## Testes Automatizados

```bash
pytest -v
```

A suíte valida:
- Carregamento de `.env` e configurações
- Validação de schema, contraste WCAG, `ast.parse` em blocos Python e `json.loads` em blocos JSON
- Proteção anti-SSRF (bloqueio de IPs privados, loopback, metadata cloud e esquemas inválidos)
- Normalização tipográfica, formatação inline e syntax highlighting multi-linguagem
- Pipeline `render_typst` (`--font-path`, `paper_size`, extração de SVG inline, limpeza de jobs em sucesso e preservação em erro)
- CLI `build_book.py` (ordenação, unificação nativa em `mode: "book"`, merge de PDFs e suporte a `.zip`)

---

## Contrato Editorial

Consulte [docs/BOOK_SCHEMA.md](docs/BOOK_SCHEMA.md) para a documentação completa de todos os campos de `metadata`, blocos de `content` e a espinha didática recomendada por parte.
