# Fontes Empacotadas (`templates/fonts`)

Este diretorio contem as fontes editoriais empacotadas com o repositorio (licenca SIL OFL 1.1), passadas automaticamente para o Typst via `--font-path templates/fonts`:

- **IBM Plex Sans** (`Regular`, `Medium`, `SemiBold`, `Bold`, `Italic`, `BoldItalic`) — titulos, headings, cabecalhos, rodapes, badges e tabelas.
- **IBM Plex Serif** (`Regular`, `Medium`, `SemiBold`, `Bold`, `Italic`, `BoldItalic`) — corpo de texto para leitura longa e confortavel.
- **IBM Plex Mono** (`Regular`, `Medium`, `SemiBold`, `Bold`, `Italic`, `BoldItalic`) — blocos de codigo, codigo inline e numeracao de linhas.

## Como usar outras fontes (ex.: Inter, Source Serif 4, JetBrains Mono)

Basta adicionar os arquivos `.ttf` ou `.otf` desejados nesta pasta e referenciar o nome exato da familia em `metadata.font_title`, `metadata.font_body` ou `metadata.font_mono`. O normalizador em `app/renderer.py` detecta automaticamente as fontes presentes em `templates/fonts/` e preserva o nome original.
