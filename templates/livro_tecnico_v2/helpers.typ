// =========================================================================
// helpers.typ — Utilitários puros reutilizáveis por theme.typ e custom_theme_typ
// =========================================================================

#let safe(value, fallback) = {
  if value == none or value == "" { fallback } else { value }
}

#let color-from(value, fallback) = {
  if value == none {
    fallback
  } else if type(value) == color {
    value
  } else if type(value) == array and value.len() == 3 {
    rgb(value.at(0, default: 0), value.at(1, default: 0), value.at(2, default: 0))
  } else if type(value) == str and value.trim().starts-with("#") and value.trim().len() == 7 {
    rgb(value.trim())
  } else {
    fallback
  }
}

#let font-stack(value, fallback-1, fallback-2) = {
  let chosen = safe(value, none)
  if chosen == none {
    (fallback-1, fallback-2)
  } else {
    (chosen, fallback-1, fallback-2)
  }
}

// Marcadores vetoriais puros (evitam fallback de fonte externa)
#let accent-bullet(color, size: 4.2pt) = box(baseline: 0.6pt)[
  #rect(width: size, height: size, radius: 1pt, fill: color)
]

#let check-dot(color) = box(baseline: 0.6pt)[
  #circle(radius: 2.6pt, fill: color)
]

#let checkbox-icon(color) = box(
  width: 7.5pt,
  height: 7.5pt,
  baseline: 1pt,
  stroke: (paint: color, thickness: 1.1pt),
  radius: 1.5pt,
)

#let parse-length(value, fallback: 92%) = {
  if value == none {
    fallback
  } else if type(value) == length or type(value) == ratio or type(value) == relative {
    value
  } else if type(value) == int or type(value) == float {
    value * 1%
  } else {
    let s = str(value).trim()
    if s.ends-with("%") {
      float(s.slice(0, s.len() - 1)) * 1%
    } else if s.ends-with("mm") {
      float(s.slice(0, s.len() - 2)) * 1mm
    } else if s.ends-with("cm") {
      float(s.slice(0, s.len() - 2)) * 1cm
    } else if s.ends-with("pt") {
      float(s.slice(0, s.len() - 2)) * 1pt
    } else {
      fallback
    }
  }
}

// 1. palette(meta) -> dict de rgb(...) e stacks de fontes
#let palette(meta) = {
  let m = if type(meta) == dictionary { meta } else { (:) }

  let primary = color-from(m.at("brand_primary", default: none), rgb(0x1E, 0x3A, 0x8A))
  let secondary = color-from(m.at("brand_secondary", default: none), rgb(0x0F, 0x76, 0x6E))
  let accent = color-from(m.at("brand_accent", default: none), rgb(0xF5, 0x9E, 0x0B))
  let ink = color-from(m.at("brand_ink", default: none), rgb(0x0B, 0x12, 0x20))
  let muted = color-from(m.at("brand_muted", default: none), rgb(0x47, 0x55, 0x69))
  let line = color-from(m.at("brand_line", default: none), rgb(0xCB, 0xD5, 0xE1))
  let paper = color-from(m.at("brand_paper", default: none), rgb(0xFF, 0xFF, 0xFF))
  let tint = color-from(m.at("brand_tint", default: none), rgb(0xF1, 0xF5, 0xF9))

  let body = color-from(m.at("color_body", default: m.at("brand_ink", default: none)), ink)
  let heading = color-from(m.at("color_heading", default: m.at("brand_primary", default: none)), primary)
  let heading_muted = color-from(
    m.at("color_heading_muted", default: m.at("brand_muted", default: none)),
    muted,
  )
  let heading_rule = color-from(
    m.at("color_heading_rule", default: m.at("brand_accent", default: none)),
    accent,
  )

  let code_bg = color-from(m.at("color_code_bg", default: none), rgb(0x0D, 0x11, 0x17))
  let code_text = color-from(m.at("color_code_text", default: none), rgb(0xE6, 0xED, 0xF6))
  let code_border = color-from(m.at("color_code_border", default: none), rgb(0x1F, 0x29, 0x37))
  let code_header_bg = color-from(m.at("color_code_header_bg", default: none), rgb(0x16, 0x1B, 0x22))
  let code_header_text = color-from(m.at("color_code_header_text", default: none), rgb(0x93, 0xC5, 0xFD))

  let table_header_bg = color-from(
    m.at("color_table_header_bg", default: m.at("brand_tint", default: none)),
    tint,
  )
  let table_header_text = color-from(
    m.at("color_table_header_text", default: m.at("color_heading", default: none)),
    heading,
  )
  let table_body_bg = color-from(
    m.at("color_table_body_bg", default: m.at("brand_paper", default: none)),
    paper,
  )
  let table_body_text = color-from(
    m.at("color_table_body_text", default: m.at("color_body", default: none)),
    body,
  )

  let font_body = font-stack(m.at("font_body", default: none), "IBM Plex Serif", "IBM Plex Sans")
  let font_title = font-stack(m.at("font_title", default: none), "IBM Plex Sans", "IBM Plex Serif")
  let font_heading = font-stack(
    m.at("font_heading", default: m.at("font_title", default: none)),
    "IBM Plex Sans",
    "IBM Plex Serif",
  )
  let font_mono = font-stack(m.at("font_mono", default: none), "IBM Plex Mono", "IBM Plex Sans")

  (
    primary: primary,
    secondary: secondary,
    accent: accent,
    ink: ink,
    muted: muted,
    line: line,
    paper: paper,
    tint: tint,
    body: body,
    heading: heading,
    heading_muted: heading_muted,
    heading_rule: heading_rule,
    code_bg: code_bg,
    code_text: code_text,
    code_border: code_border,
    code_header_bg: code_header_bg,
    code_header_text: code_header_text,
    table_header_bg: table_header_bg,
    table_header_text: table_header_text,
    table_body_bg: table_body_bg,
    table_body_text: table_body_text,
    font_body: font_body,
    font_title: font_title,
    font_heading: font_heading,
    font_mono: font_mono,
  )
}

// 2. paper-dims(options) -> (width, height, margin, body_size, code_size, ...)
#let paper-dims(options) = {
  let opts = if type(options) == dictionary { options } else { (:) }
  let raw = lower(str(safe(opts.at("paper_size", default: "a4"), "a4")))
  if raw == "a5" {
    (
      width: 148mm,
      height: 210mm,
      margin: (top: 17mm, bottom: 16mm, left: 16mm, right: 16mm),
      body_size: 9.5pt,
      code_size: 7.4pt,
      cover_title_size: 23pt,
      cover_margin_x: 14mm,
    )
  } else if raw == "letter" {
    (
      width: 215.9mm,
      height: 279.4mm,
      margin: (top: 22mm, bottom: 20mm, left: 22mm, right: 22mm),
      body_size: 10.5pt,
      code_size: 8pt,
      cover_title_size: 30pt,
      cover_margin_x: 20mm,
    )
  } else if raw == "6x9" or raw == "trade" {
    (
      width: 152.4mm,
      height: 228.6mm,
      margin: (top: 18mm, bottom: 17mm, left: 17mm, right: 17mm),
      body_size: 9.8pt,
      code_size: 7.6pt,
      cover_title_size: 24pt,
      cover_margin_x: 15mm,
    )
  } else if raw == "royal" {
    (
      width: 156mm,
      height: 234mm,
      margin: (top: 19mm, bottom: 18mm, left: 18mm, right: 18mm),
      body_size: 10pt,
      code_size: 7.8pt,
      cover_title_size: 25pt,
      cover_margin_x: 16mm,
    )
  } else {
    (
      width: 210mm,
      height: 297mm,
      margin: (top: 22mm, bottom: 20mm, left: 22mm, right: 22mm),
      body_size: 10.5pt,
      code_size: 8pt,
      cover_title_size: 30pt,
      cover_margin_x: 20mm,
    )
  }
}

// 3. render-rich(value, ...) -> content
// Parser recursivo seguro para Markdown inline:
//   - suporta `codigo` (preservando espacos ao redor)
//   - suporta aninhamento como **Entrar em *detached HEAD*:** e **Use `git diff`**
//   - suporta ***negrito e italico***, **negrito** e *italico*
#let _inline-code-pill(code_text, p, dark: false) = {
  let pill_bg = if dark { rgb(255, 255, 255, 26) } else { p.tint }
  let pill_border = if dark { rgb(255, 255, 255, 65) } else { p.line }
  let pill_fg = if dark { rgb(248, 250, 252) } else { p.primary }
  box(
    fill: pill_bg,
    stroke: (paint: pill_border, thickness: 0.45pt),
    inset: (x: 3pt, y: 1pt),
    outset: (y: 1.2pt),
    radius: 2.5pt,
  )[#text(font: p.font_mono, size: 0.86em, weight: "regular", fill: pill_fg, hyphenate: false)[#code_text]]
}

#let _render-rich-rec(s, p, dark: false, depth: 0) = {
  if s == "" {
    []
  } else if depth > 12 {
    [#s]
  } else {
    let m_code = s.match(regex("`[^`\\n]+`"))
    let m_bi = s.match(regex("\\*\\*\\*[^*\\n]+?\\*\\*\\*"))
    let m_bold = s.match(regex("\\*\\*[^\\n]+?\\*\\*"))
    let m_ital = s.match(regex("\\*[^*\\n]+?\\*"))

    // Escolhe a ocorrencia mais a esquerda (em empate: code > bold_italic > bold > italic)
    let best_kind = none
    let best_match = none

    if m_code != none {
      best_kind = "code"
      best_match = m_code
    }
    if m_bi != none and (best_match == none or m_bi.start < best_match.start) {
      best_kind = "bold_italic"
      best_match = m_bi
    }
    if m_bold != none and (best_match == none or m_bold.start < best_match.start) {
      best_kind = "bold"
      best_match = m_bold
    }
    if m_ital != none and (best_match == none or m_ital.start < best_match.start) {
      best_kind = "italic"
      best_match = m_ital
    }

    if best_match == none {
      [#s]
    } else {
      let before = s.slice(0, best_match.start)
      let raw_tok = best_match.text
      let after = s.slice(best_match.end)

      if before != "" {
        [#before]
      }
      if best_kind == "code" {
        let inner = raw_tok.slice(1, raw_tok.len() - 1)
        _inline-code-pill(inner, p, dark: dark)
      } else if best_kind == "bold_italic" {
        let inner = raw_tok.slice(3, raw_tok.len() - 3)
        strong(emph(_render-rich-rec(inner, p, dark: dark, depth: depth + 1)))
      } else if best_kind == "bold" {
        let inner = raw_tok.slice(2, raw_tok.len() - 2)
        // Trata casos como **fluxos *limpos*** onde o * fecha o italico logo antes do **
        if after.starts-with("*") and calc.rem(inner.matches("*").len(), 2) == 1 {
          inner = inner + "*"
          after = after.slice(1)
        }
        strong(_render-rich-rec(inner, p, dark: dark, depth: depth + 1))
      } else if best_kind == "italic" {
        let inner = raw_tok.slice(1, raw_tok.len() - 1)
        emph(_render-rich-rec(inner, p, dark: dark, depth: depth + 1))
      }
      if after != "" {
        _render-rich-rec(after, p, dark: dark, depth: depth + 1)
      }
    }
  }
}

#let _coerce-rich-str(value) = {
  if value == none {
    ""
  } else if type(value) == str {
    value
  } else if type(value) == array {
    value.map(x => _coerce-rich-str(x)).filter(x => x != "").join(" · ")
  } else if type(value) == dictionary {
    let t = safe(value.at("title", default: ""), "")
    let d = safe(value.at("text", default: value.at("body", default: "")), "")
    if t != "" and d != "" { "**" + str(t) + ":** " + str(d) } else { str(t) + str(d) }
  } else {
    str(value)
  }
}

#let render-rich(value, meta: (:), dark: false) = {
  if value == none {
    []
  } else {
    let p = palette(meta)
    let s = _coerce-rich-str(value)
    if s == "" { [] } else { _render-rich-rec(s, p, dark: dark, depth: 0) }
  }
}

// 4. callout-meta(kind, meta) -> (label, color, bg, is_checklist)
#let callout-meta(kind, meta) = {
  let p = palette(meta)
  let k = lower(str(safe(kind, "nota")))
  if k == "problema" or k == "problem" {
    (label: "PROBLEMA REAL", color: rgb(0xDC, 0x26, 0x26), bg: rgb(0xFE, 0xF2, 0xF2), is_checklist: false)
  } else if k == "modelo_mental" or k == "mental_model" {
    (label: "MODELO MENTAL", color: rgb(0x4F, 0x46, 0xE5), bg: rgb(0xEE, 0xF2, 0xFF), is_checklist: false)
  } else if k == "arquitetura" or k == "architecture" {
    (label: "ARQUITETURA & FLUXO", color: rgb(0x7C, 0x3A, 0xED), bg: rgb(0xF5, 0xF3, 0xFF), is_checklist: false)
  } else if k == "estudo_de_caso" or k == "case" or k == "caso" {
    (label: "ESTUDO DE CASO", color: rgb(0x02, 0x84, 0xC7), bg: rgb(0xF0, 0xF9, 0xFF), is_checklist: false)
  } else if k == "erro_comum" or k == "erro" or k == "error" or k == "armadilha" {
    (label: "ERRO COMUM", color: rgb(0xD9, 0x77, 0x06), bg: rgb(0xFF, 0xFB, 0xEB), is_checklist: false)
  } else if k == "boa_pratica" or k == "pratica" or k == "best_practice" {
    (label: "BOA PRÁTICA", color: rgb(0x05, 0x96, 0x69), bg: rgb(0xEC, 0xFD, 0xF5), is_checklist: false)
  } else if k == "dica" or k == "tip" {
    (label: "DICA PRÁTICA", color: rgb(0x05, 0x96, 0x69), bg: rgb(0xEC, 0xFD, 0xF5), is_checklist: false)
  } else if k == "atencao" or k == "alerta" or k == "warning" or k == "aviso" {
    (label: "ATENÇÃO", color: rgb(0xEA, 0x58, 0x0C), bg: rgb(0xFF, 0xF7, 0xED), is_checklist: false)
  } else if k == "conexao" or k == "next" {
    (label: "CONEXÃO COM A PRÓXIMA PARTE", color: p.primary, bg: p.tint, is_checklist: false)
  } else if k == "checklist" {
    (label: "CHECKLIST PROFISSIONAL", color: rgb(0x0D, 0x94, 0x88), bg: rgb(0xF0, 0xFD, 0xFA), is_checklist: true)
  } else if k == "tradeoff" or k == "trade_off" or k == "trade-off" {
    (label: "TRADE-OFF", color: rgb(0x7C, 0x3A, 0xED), bg: rgb(0xF5, 0xF3, 0xFF), is_checklist: false)
  } else {
    (label: "NOTA EDITORIAL", color: p.primary, bg: p.tint, is_checklist: false)
  }
}

#let _theme-value(theme, key) = {
  if type(theme) == dictionary {
    theme.at(key, default: none)
  } else {
    none
  }
}

#let _token-color(theme, kind, fallback) = {
  if kind == "keyword" {
    color-from(_theme-value(theme, "keyword"), rgb(0xC7, 0x92, 0xEA))
  } else if kind == "string" {
    color-from(_theme-value(theme, "string"), rgb(0xA5, 0xD6, 0xA7))
  } else if kind == "comment" {
    color-from(_theme-value(theme, "comment"), rgb(0x7F, 0x8C, 0x9F))
  } else if kind == "number" {
    color-from(_theme-value(theme, "number"), rgb(0xF7, 0x8C, 0x6C))
  } else if kind == "function" {
    color-from(_theme-value(theme, "function"), rgb(0x82, 0xAA, 0xFF))
  } else if kind == "decorator" {
    color-from(_theme-value(theme, "decorator"), rgb(0xFF, 0xCB, 0x6B))
  } else if kind == "operator" {
    color-from(_theme-value(theme, "operator"), rgb(0x89, 0xDD, 0xFF))
  } else if kind == "plain" {
    color-from(_theme-value(theme, "plain"), fallback)
  } else {
    color-from(_theme-value(theme, "text"), fallback)
  }
}

// 5. render-code-lines(block, meta) -> content
#let render-code-lines(block, meta, code-size: 8pt) = {
  let p = palette(meta)
  let theme = if type(block.at("theme", default: none)) == dictionary {
    block.at("theme")
  } else if type(block.at("tema", default: none)) == dictionary {
    block.at("tema")
  } else {
    (:)
  }
  let code_ink = color-from(_theme-value(theme, "text"), p.code_text)
  let code_line_number = color-from(_theme-value(theme, "line_number"), rgb(0x6B, 0x72, 0x80))
  let content = str(block.at("content", default: block.at("code", default: "")))
  let lines = content.split("\n")
  let segments = block.at("segments", default: none)
  let raw_hl = block.at("highlight_lines", default: ())
  let hl = if type(raw_hl) == array { raw_hl } else { () }

  set text(hyphenate: false)
  set par(justify: false, leading: 0.48em)
  for (idx, line) in lines.enumerate() {
    let line_num = idx + 1
    let is_hl = hl.contains(line_num)
    std.block(
      width: 100%,
      inset: (left: 10pt, right: 10pt, top: 1.4pt, bottom: 1.4pt),
      fill: if is_hl { rgb(245, 158, 11, 32) } else { none },
      stroke: if is_hl { (left: (paint: p.accent, thickness: 2.2pt)) } else { none },
    )[
      #box(width: 18pt)[
        #align(right)[
          #text(
            font: p.font_mono,
            size: 7.2pt,
            fill: if is_hl { p.accent } else { code_line_number },
            hyphenate: false,
          )[#str(line_num)]
        ]
      ]#h(8pt)#{
        if type(segments) == array and idx < segments.len() and type(segments.at(idx, default: none)) == array {
          for seg in segments.at(idx, default: ()) {
            let seg_text = seg.at("text", default: "")
            let seg_kind = seg.at("kind", default: "plain")
            let seg_fill = _token-color(theme, seg_kind, code_ink)
            text(font: p.font_mono, size: code-size, fill: seg_fill, hyphenate: false)[#seg_text]
          }
        } else {
          text(font: p.font_mono, size: code-size, fill: code_ink, hyphenate: false)[#line]
        }
      }
    ]
  }
}

// Utilitario para contagem de linhas de um bloco de codigo (para breakable: line-count > 22)
#let code-line-count(block) = {
  let content = str(block.at("content", default: block.at("code", default: "")))
  if content == "" { 0 } else { content.split("\n").len() }
}

// Utilitario para construir tabelas sem exigir operador spread (`..`) nos temas
#let build-table(
  columns: 1,
  stroke: none,
  fill: none,
  inset: (x: 7pt, y: 6pt),
  align: left + horizon,
  header-cells: (),
  body-cells: (),
) = {
  if header-cells.len() > 0 {
    table(
      columns: columns,
      stroke: stroke,
      fill: fill,
      inset: inset,
      align: align,
      table.header(..header-cells),
      ..body-cells,
    )
  } else {
    table(
      columns: columns,
      stroke: stroke,
      fill: fill,
      inset: inset,
      align: align,
      ..body-cells,
    )
  }
}

// Formata texto de cabecalho de heading com numeracao opcional
#let format-heading-title(it) = {
  if it.numbering != none {
    counter(heading).display(it.numbering) + " " + it.body
  } else {
    it.body
  }
}

// Calcula alpha normalizado (0..255) e fill translucido dinamico a partir de p.ink
#let resolve-overlay-alpha(meta, default: 185) = {
  let raw = meta.at("cover_overlay_alpha", default: default)
  if type(raw) == int or type(raw) == float {
    calc.max(0, calc.min(255, int(raw)))
  } else {
    default
  }
}

#let overlay-color(base-color, alpha) = {
  let a = calc.max(0, calc.min(255, int(alpha)))
  let transp = calc.round((255 - a) / 255 * 100) * 1%
  base-color.transparentize(transp)
}

#let format-item-str(item) = {
  if type(item) == dictionary {
    let t = safe(item.at("title", default: ""), "")
    let d = safe(item.at("text", default: item.at("body", default: "")), "")
    if t != "" and d != "" { "**" + t + ":** " + d } else { t + d }
  } else {
    str(item)
  }
}

// 6. render-diagram-graphic(block) -> content
#let render-diagram-graphic(block) = {
  let width_len = parse-length(block.at("width", default: none), fallback: 92%)
  let svg_file = block.at("svg_file", default: block.at("resolved_path", default: none))
  let svg_inline = block.at("svg", default: none)
  let diagram_text = block.at("diagram_text", default: none)

  if svg_file != none and svg_file != "" {
    image(svg_file, width: width_len)
  } else if type(svg_inline) == str and svg_inline.trim() != "" {
    image(bytes(svg_inline), format: "svg", width: width_len)
  } else if type(diagram_text) == str and diagram_text.trim() != "" {
    set text(hyphenate: false)
    align(left)[#raw(block: true, diagram_text)]
  } else {
    let alt = safe(block.at("caption", default: none), safe(block.at("alt", default: none), "Diagrama"))
    text(size: 9pt, style: "italic", fill: rgb(0x64, 0x74, 0x8B))[[Mídia indisponível: #alt]]
  }
}
