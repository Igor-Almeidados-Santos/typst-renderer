// =========================================================================
// tech_07_cyber_warroom.typ — Cyber Warroom (Security & Incident Lab)
// Cibersegurança, pentest, AppSec, Red/Blue Team, resposta a incidentes
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let ops_id = if ch_num != none and pt_num != none { "OP-" + str(ch_num) + "." + str(pt_num) } else { "WARROOM" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_mono, size: 7.6pt, fill: p.muted)
      #box(fill: p.ink, inset: (x: 4.5pt, y: 1.5pt), radius: 1pt)[#text(fill: p.accent, weight: "bold")[#ops_id]]
      #h(6pt)#render-rich(book_title, meta: meta)
      #h(1fr)#text(weight: "bold", fill: p.primary)[SEC \/\/ OPS]
      #v(-2pt)#line(length: 100%, stroke: 0.8pt + p.ink)
    ],
    footer: [
      #line(length: 100%, stroke: 0.6pt + p.line)
      #v(-3pt)
      #set text(font: p.font_mono, size: 7.6pt, fill: p.muted)
      #[#ops_id \/\/ TACTICAL REPORT]
      #h(1fr)
      #box(fill: p.primary, inset: (x: 5pt, y: 1.2pt), radius: 1pt)[#text(weight: "bold", fill: white)[#context counter(page).display()]]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.65em, spacing: 0.85em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: faixa brand_tint com dupla barra vertical esquerda (brand_primary + brand_accent)
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true, width: 100%, fill: p.tint, stroke: (left: 3pt + p.primary), inset: 0pt, radius: 1pt)[
      #std.block(width: 100%, stroke: (left: 2pt + p.accent), inset: (x: 9pt, y: 6pt))[
        #text(font: p.font_heading, size: 15pt, weight: "bold", fill: p.ink)[#format-heading-title(it)]
      ]
    ]
  }
  // H2: marcador angular + sublinha curta
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_mono, size: 10pt, weight: "bold", fill: p.accent)[>> ]
      #text(font: p.font_heading, size: 12.2pt, weight: "bold", fill: p.primary)[#format-heading-title(it)]
      #v(-2pt)#line(length: 22mm, stroke: 1.4pt + p.accent)
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_mono, size: 10pt, weight: "bold", fill: p.secondary)[> #format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [#set text(font: p.font_mono, size: 8pt, fill: p.muted); #it]
  body
}

#let render-cover(meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let title = safe(meta.at("title", default: meta.at("book_title", default: "Sem título")), "Sem título")
  let subtitle = safe(meta.at("subtitle", default: ""), "")
  let author = safe(meta.at("author", default: "Autor"), "Autor")
  let date = safe(meta.at("date", default: ""), "")
  let edition = safe(meta.at("edition", default: "Edição 1"), "Edição 1")
  let level = safe(meta.at("level", default: "TLP:AMBER"), "TLP:AMBER")
  let blurb = meta.at("blurb", default: "")
  let bullets = meta.at("bullets", default: ())
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 205)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.ink, header: none, footer: none)

  // Arte full-bleed escura com overlay controlavel
  if cover_file != none {
    place(top + left)[#image(cover_file, width: dims.width, height: dims.height, fit: "cover")]
    if alpha > 0 {
      place(top + left)[#rect(
        width: dims.width, height: dims.height,
        fill: gradient.linear(
          overlay-color(p.ink, calc.max(0, alpha - 20)),
          overlay-color(p.ink, alpha),
          overlay-color(p.ink, calc.min(255, alpha + 35)),
          angle: 90deg,
        ),
      )]
    }
  } else {
    place(top + left)[#rect(width: dims.width, height: dims.height, fill: p.ink)]
  }

  // Barra superior tatica de classificacao
  place(top + left)[
    #std.block(width: dims.width, fill: overlay-color(p.code_header_bg, 235), stroke: (bottom: 2pt + p.accent), inset: (x: dims.cover_margin_x, y: 4.5mm))[
      #text(font: p.font_mono, size: 8.2pt, weight: "bold", fill: p.accent)[CLASSIFICAÇÃO \/\/ #upper(str(level))]
      #h(1fr)
      #text(font: p.font_mono, size: 8.2pt, weight: "bold", fill: white)[#upper(edition)]
    ]
  ]

  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x, top: 28mm, bottom: 16mm))[
    // Bloco de titulo com barra lateral dupla de acento
    #std.block(width: 100%, stroke: (left: 4pt + p.accent), inset: 0pt)[
      #std.block(width: 100%, stroke: (left: 2pt + p.primary), inset: (left: 12pt, y: 4pt))[
        #set par(justify: false, leading: 0.35em)
        #text(font: p.font_title, size: dims.cover_title_size, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]
        #if subtitle != "" [
          #v(5mm)
          #set par(leading: 0.52em)
          #text(font: p.font_mono, size: 11pt, fill: p.tint)[#render-rich(subtitle, meta: meta, dark: true)]
        ]
      ]
    ]
    #v(7mm)
    #text(font: p.font_mono, size: 9.5pt, weight: "bold", fill: p.accent)[OPERADOR: ]#text(font: p.font_title, size: 10pt, fill: white)[#author]#if date != "" [#h(10pt)#text(font: p.font_mono, size: 9pt, fill: p.tint)[| #date]]

    #v(1fr)
    #if blurb != "" or (type(bullets) == array and bullets.len() > 0) [
      #std.block(width: 100%, fill: overlay-color(p.ink, 225), stroke: (top: 2pt + p.accent, rest: 0.7pt + p.code_border), inset: 14pt, radius: 1.5pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[BRIEFING DE AMEAÇAS & ESCOPO]
        #if blurb != "" [#v(4pt)#text(font: p.font_body, size: 9.8pt, fill: p.tint)[#render-rich(blurb, meta: meta, dark: true)]]
        #if type(bullets) == array and bullets.len() > 0 [
          #v(5pt)
          #for item in bullets [
            #grid(columns: (14pt, 1fr), gutter: 4pt, text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.accent)[>>], std.block(inset: (bottom: 2pt))[#text(font: p.font_title, size: 9.3pt, fill: white)[#render-rich(item, meta: meta, dark: true)]])
          ]
        ]
      ]
    ]
  ]
  pagebreak(weak: true)
}

#let render-toc(meta, content) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin, header: none,
    footer: [#line(length: 100%, stroke: 0.6pt + p.line)#v(-3pt)#set text(font: p.font_mono, size: 7.8pt, fill: p.muted); #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "bold", fill: p.primary)[#context counter(page).display()]],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 4pt))[#repeat(text(font: p.font_mono, size: 7.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(8pt, weak: true); std.block(below: 2.5pt)[#text(font: p.font_mono, size: 10pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_heading, size: 9.6pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#it]] }

  std.block(width: 100%, fill: p.ink, stroke: (left: 4pt + p.accent), inset: (x: 10pt, y: 7pt), radius: 1pt)[
    #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[OPS INDEX \/\/ WARROOM]
    #v(2pt)
    #text(font: p.font_heading, size: 19pt, weight: "bold", fill: white)[Sumário]
  ]
  v(6mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.4em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(font: p.font_mono, size: 10.5pt, weight: "bold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
      else if t == "paragraph" { par[#render-rich(blk.at("text", default: ""), meta: meta)] }
      else if t == "list" { for item in blk.at("items", default: ()) { std.block(inset: (left: 3mm, top: 1mm, bottom: 1mm))[#render-rich(format-item-str(item), meta: meta)] } }
      v(2mm)
    }
  }
  pagebreak(weak: true)
}

#let render-part-opening(meta, content) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let ch_num = meta.at("chapter_number", default: none)
  let ch_title = meta.at("chapter_title", default: none)
  let ch_summary = meta.at("chapter_summary", default: none)
  let ch_objs = meta.at("learning_objectives", default: ())
  let ch_parts = meta.at("chapter_parts", default: ())
  let pt_num = meta.at("part_number", default: none)
  let pt_title = meta.at("part_title", default: none)
  let pt_summary = meta.at("part_summary", default: none)
  let pt_prereqs = meta.at("prerequisites", default: none)
  let pt_sections = meta.at("part_sections", default: ())
  let reading_time = meta.at("reading_time", default: none)
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    std.block(width: 100%, fill: p.ink, stroke: (top: 3pt + p.accent, left: 4pt + p.primary), inset: 15pt, radius: 1.5pt)[
      #box(fill: p.accent, inset: (x: 6pt, y: 2pt), radius: 1pt)[#text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.ink)[MISSION \/\/ CAPÍTULO #ch_num]]
      #v(6pt)
      #set par(justify: false, leading: 0.4em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 22pt, weight: "bold", fill: white)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta, dark: true)]
      ] else [
        #text(font: p.font_heading, size: 22pt, weight: "bold", fill: white)[#render-rich(ch_title, meta: meta, dark: true)]
      ]
    ]
    if ch_summary != none and ch_summary != "" {
      v(6mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 3pt + p.primary, rest: 0.6pt + p.line), inset: 11pt)[
        #text(font: p.font_mono, size: 7.8pt, weight: "bold", fill: p.primary)[ESCOPO DA OPERAÇÃO]
        #v(3pt)#render-rich(ch_summary, meta: meta)
      ]
    }
    if type(ch_objs) == array and ch_objs.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.secondary)[VETORES & OBJETIVOS]
        #v(4pt)
        #for obj in ch_objs [#grid(columns: (14pt, 1fr), gutter: 4pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[>>], std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(6mm)
      std.block(width: 100%, fill: p.tint, inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.ink)[FASES DO RELATÓRIO]
        #v(4pt)
        #for cp in ch_parts [#grid(columns: (42pt, 1fr), gutter: 6pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.primary)[FASE #cp.at("part_number", default: "")], std.block(inset: (bottom: 2.5pt))[#render-rich(cp.at("part_title", default: ""), meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    std.block(width: 100%, fill: p.ink, stroke: (left: 4pt + p.accent), inset: 13pt, radius: 1.5pt)[
      #box(fill: p.primary, inset: (x: 6pt, y: 2pt), radius: 1pt)[#text(font: p.font_mono, size: 7.8pt, weight: "bold", fill: white)[PARTE #pt_num]]#if reading_time != none and reading_time != "" [#h(6pt)#box(fill: p.code_header_bg, stroke: 0.5pt + p.accent, inset: (x: 6pt, y: 2pt), radius: 1pt)[#text(font: p.font_mono, size: 7.8pt, fill: p.accent)[JANELA: #reading_time]]]
      #v(5pt)
      #set par(justify: false, leading: 0.42em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 18.5pt, weight: "bold", fill: white)[#it.body]
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta, dark: true)]
      ] else [
        #text(font: p.font_heading, size: 18.5pt, weight: "bold", fill: white)[#render-rich(pt_title, meta: meta, dark: true)]
      ]
    ]
    if pt_summary != none and pt_summary != "" {
      v(5mm)
      std.block(width: 100%, fill: p.tint, stroke: 0.6pt + p.line, inset: 10pt)[
        #text(font: p.font_mono, size: 7.6pt, weight: "bold", fill: p.primary)[ESCOPO: ]#render-rich(pt_summary, meta: meta)
      ]
    }
    if pt_prereqs != none and pt_prereqs != "" {
      v(4mm)
      std.block(width: 100%, stroke: (left: 2.5pt + p.muted, rest: 0.5pt + p.line), inset: 9pt)[
        #text(font: p.font_mono, size: 7.6pt, weight: "bold", fill: p.muted)[PRÉ-REQUISITOS: ]#render-rich(pt_prereqs, meta: meta)
      ]
    }
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: (top: 1.5pt + p.primary, rest: 0.6pt + p.line), inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.primary)[ROTEIRO TÁTICO]
        #v(4pt)
        #for (i, sec) in pt_sections.enumerate() [#grid(columns: (20pt, 1fr), gutter: 5pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[#(if i + 1 < 10 { "0" + str(i + 1) } else { str(i + 1) })], std.block(inset: (bottom: 2.5pt))[#render-rich(sec, meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }
}

#let render-callout(block, meta) = {
  let p = palette(meta)
  let raw_k = lower(str(safe(block.at("kind", default: "nota"), "nota")))
  let cm = callout-meta(raw_k, meta)
  let sev_tag = if raw_k == "problema" { "THREAT // " + cm.label }
    else if raw_k == "boa_pratica" or raw_k == "dica" { "MITIGATION // " + cm.label }
    else if raw_k == "erro_comum" or raw_k == "atencao" { "DETECTION // " + cm.label }
    else if raw_k == "estudo_de_caso" { "POST-MORTEM // " + cm.label }
    else { cm.label }
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  // Tarja superior fina de severidade + cantos secos (1.5pt)
  std.block(
    width: 100%,
    fill: cm.bg,
    stroke: (top: 2.5pt + cm.color, rest: 0.6pt + p.line),
    inset: (x: 11pt, y: 9pt),
    radius: 1.5pt,
    breakable: true,
  )[
    #std.block(sticky: true)[
      #box(fill: cm.color, inset: (x: 5pt, y: 1.5pt), radius: 1pt)[#text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: white)[#sev_tag]]
      #if title != none and title != "" [#v(3pt)#text(font: p.font_heading, size: 10.2pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(3pt)
    #set par(justify: false, leading: 0.6em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [
        #grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { text(font: p.font_mono, size: 8pt, weight: "bold", fill: cm.color)[>>] }, std.block(inset: (bottom: 2pt))[#render-rich(format-item-str(item), meta: meta)])
      ]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "bash")), "bash")
  let title = safe(block.at("title", default: block.at("filename", default: "incident-log")), "incident-log")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 1.5pt, stroke: (left: 3pt + p.accent, rest: 0.8pt + p.code_border), fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 10pt, y: 5pt), fill: p.code_header_bg, stroke: (bottom: 0.6pt + p.code_border), sticky: true)[
      #text(font: p.font_mono, size: 7.6pt, weight: "bold", fill: p.accent)[CMD \/\/ ]
      #text(font: p.font_mono, size: 7.8pt, weight: "semibold", fill: p.code_text)[#title]
      #h(1fr)
      #text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: p.code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 6pt, bottom: 6pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(font: p.font_mono, size: 7.8pt, fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_mono, size: 8.4pt, weight: "bold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.52em); #text(size: 9pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: if y == 0 { 1.5pt + p.ink } else { 0.5pt + p.line }, bottom: if y == 0 { 1.2pt + p.accent } else { 0.5pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
        inset: (x: 6.5pt, y: 5.5pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, fill: p.tint, stroke: (top: 2pt + p.primary, rest: 0.7pt + p.line), inset: 10pt, radius: 1.5pt)[
    #align(center)[#render-diagram-graphic(block)]
  ]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = {
  let p = palette(meta)
  let title = safe(block.at("title", default: "Protocolo de Auditoria & Hardening"), "Protocolo de Auditoria & Hardening")
  let items = block.at("items", default: ())
  std.block(width: 100%, fill: p.tint, stroke: (top: 2.5pt + p.primary, rest: 0.7pt + p.line), inset: (x: 11pt, y: 9pt), radius: 1.5pt, breakable: true)[
    #std.block(sticky: true)[
      #box(fill: p.ink, inset: (x: 5pt, y: 1.5pt), radius: 1pt)[#text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: p.accent)[AUDIT PROTOCOL]]
      #v(3pt)#text(font: p.font_heading, size: 10.2pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
    ]
    #v(4pt)
    #for (i, item) in items.enumerate() [
      #grid(columns: (13pt, 22pt, 1fr), gutter: 4pt, checkbox-icon(p.primary), text(font: p.font_mono, size: 7.8pt, weight: "bold", fill: p.muted)[A#(i + 1)], std.block(inset: (bottom: 2.5pt))[#render-rich(format-item-str(item), meta: meta)])
    ]
  ]
}

#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "boa_pratica")
  if m.at("title", default: none) == none { m.insert("title", "Contramedidas imediatas") }
  render-callout(m, meta)
}

#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, fill: p.tint, inset: (x: 11pt, y: 7pt), stroke: (left: 3pt + p.accent))[
    #text(font: p.font_body, style: "italic", size: 10pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(2pt)#text(font: p.font_mono, size: 7.8pt, fill: p.muted)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
