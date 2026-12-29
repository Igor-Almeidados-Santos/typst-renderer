// =========================================================================
// tech_03_code_atelier.typ — Code Atelier (Linguagens, Lógica & Algoritmos)
// Estética: Didática refinada, clareza passo a passo, harmonia editorial
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let label = if ch_num != none and pt_num != none { "Capítulo " + str(ch_num) + " — Parte " + str(pt_num) } else { "" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "medium")[#label]
      #v(-2pt)#line(length: 100%, stroke: (paint: p.line, thickness: 0.6pt))
    ],
    footer: [
      #line(length: 100%, stroke: (paint: p.line, thickness: 0.4pt))
      #v(-3pt)
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #label#h(1fr)#text(weight: "semibold", fill: p.heading)[#context counter(page).display()]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.68em, spacing: 0.9em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 16.5pt, weight: "bold", fill: p.heading)[#format-heading-title(it)]
      #v(-2pt)
      #line(length: 30mm, stroke: (paint: p.heading_rule, thickness: 2pt))
    ]
  }
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 13pt, weight: "bold", fill: p.secondary)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 11pt, weight: "semibold", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [#set text(font: p.font_title, size: 8.6pt, style: "italic", fill: p.muted); #it]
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
  let level = meta.at("level", default: none)
  let blurb = meta.at("blurb", default: "")
  let bullets = meta.at("bullets", default: ())
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 185)

  set page(width: dims.width, height: dims.height, margin: 0mm, header: none, footer: none)

  if cover_file != none {
    place(top + left)[#image(cover_file, width: dims.width, height: dims.height, fit: "cover")]
    if alpha > 0 {
      place(top + left)[#rect(
        width: dims.width, height: dims.height,
        fill: gradient.linear(
          overlay-color(p.ink, calc.max(0, alpha - 25)),
          overlay-color(p.ink, alpha),
          overlay-color(p.ink, calc.min(255, alpha + 35)),
          angle: 90deg,
        ),
      )]
    }
  } else {
    place(top + left)[#rect(width: dims.width, height: dims.height, fill: gradient.linear(p.primary, p.ink, angle: 135deg))]
  }

  place(top + left)[#rect(width: dims.width, height: 5.5mm, fill: p.accent)]

  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x, top: 24mm, bottom: 18mm))[
    #box(fill: p.accent, inset: (x: 8pt, y: 4pt), radius: 3pt)[#text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.ink)[#upper(edition)]]#if level != none and level != "" [#h(6pt)#box(fill: overlay-color(p.paper, 35), stroke: 0.7pt + overlay-color(p.paper, 90), inset: (x: 8pt, y: 4pt), radius: 3pt)[#text(font: p.font_title, size: 8.5pt, weight: "semibold", fill: white)[#upper(str(level))]]]
    #v(14mm)
    #set par(justify: false, leading: 0.36em)
    #text(font: p.font_title, size: dims.cover_title_size, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]
    #if subtitle != "" [#v(5mm)#set par(leading: 0.55em); #text(font: p.font_title, size: 12.8pt, fill: p.tint)[#render-rich(subtitle, meta: meta, dark: true)]]
    #v(8mm)
    #line(length: 48mm, stroke: (paint: p.accent, thickness: 2.5pt))
    #v(7mm)
    #text(font: p.font_title, size: 11pt, weight: "semibold", fill: white)[#author]#if date != "" [#h(10pt)#text(font: p.font_title, size: 10pt, fill: p.tint)[|  #date]]
    #v(1fr)
    #if blurb != "" or (type(bullets) == array and bullets.len() > 0) [
      #std.block(width: 100%, fill: overlay-color(p.ink, 220), stroke: (left: 3.5pt + p.accent, rest: 0.6pt + overlay-color(p.paper, 45)), inset: (x: 15pt, y: 13pt), radius: 4pt)[
        #text(font: p.font_title, size: 8.8pt, weight: "bold", fill: p.accent)[SOBRE ESTE LIVRO]
        #if blurb != "" [#v(4pt)#text(font: p.font_body, size: 10pt, fill: p.tint)[#render-rich(blurb, meta: meta, dark: true)]]
        #if type(bullets) == array and bullets.len() > 0 [
          #v(6pt)
          #for item in bullets [
            #grid(columns: (10pt, 1fr), gutter: 4pt, accent-bullet(p.accent, size: 4pt), std.block(inset: (bottom: 2.5pt))[#text(font: p.font_title, size: 9.5pt, fill: white)[#render-rich(item, meta: meta, dark: true)]])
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
    footer: [
      #line(length: 100%, stroke: (paint: p.line, thickness: 0.4pt))
      #v(-3pt)
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "semibold", fill: p.heading)[#context counter(page).display()]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[#repeat(text(size: 8.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 3pt)[#text(font: p.font_heading, size: 10.8pt, weight: "bold", fill: p.heading)[#it]] }
  show outline.entry.where(level: 2): it => { v(3.5pt, weak: true); std.block(below: 2pt)[#text(font: p.font_heading, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.accent)[ROTEIRO DE ESTUDO]
  v(2pt)
  text(font: p.font_heading, size: 22pt, weight: "bold", fill: p.heading)[Sumário]
  v(3pt)
  line(length: 36mm, stroke: (paint: p.heading_rule, thickness: 2pt))
  v(6mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.4em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(font: p.font_heading, size: 12pt, weight: "bold", fill: p.heading)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
      else if t == "paragraph" { par[#render-rich(blk.at("text", default: ""), meta: meta)] }
      else if t == "list" { for item in blk.at("items", default: ()) { std.block(inset: (left: 3mm, top: 1.2mm, bottom: 1.2mm))[#render-rich(format-item-str(item), meta: meta)] } }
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
    set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.tint, header: none, footer: none)
    let ch_str = if type(ch_num) == int and ch_num < 10 { "0" + str(ch_num) } else { str(ch_num) }
    std.block(width: dims.width, height: 50mm, fill: p.primary, inset: (x: dims.cover_margin_x, y: 12mm))[
      #align(bottom + left)[
        #text(font: p.font_title, size: 9.5pt, weight: "bold", fill: p.accent)[CAPÍTULO #ch_str]
        #v(2pt)
        #text(font: p.font_title, size: 42pt, weight: "bold", fill: white)[#ch_str]
      ]
    ]
    pad(x: dims.cover_margin_x, top: 15mm, bottom: 16mm)[
      #set par(justify: false, leading: 0.44em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 23pt, weight: "bold", fill: p.heading)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 23pt, weight: "bold", fill: p.heading)[#render-rich(ch_title, meta: meta)]
      ]
      #v(5mm)#line(length: 54mm, stroke: 2.5pt + p.heading_rule)
      #if ch_summary != none and ch_summary != "" [#v(7mm)#set par(justify: true); #text(size: 10.8pt)[#render-rich(ch_summary, meta: meta)]]
      #if type(ch_objs) == array and ch_objs.len() > 0 [
        #v(8mm)
        #std.block(width: 100%, fill: p.paper, stroke: (left: 3pt + p.secondary, rest: 0.6pt + p.line), inset: 13pt, radius: 4pt)[
          #text(font: p.font_title, size: 8.8pt, weight: "bold", fill: p.secondary)[OBJETIVOS DESTE CAPÍTULO]
          #v(5pt)
          #for obj in ch_objs [#grid(columns: (10pt, 1fr), gutter: 5pt, check-dot(p.secondary), std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])]
        ]
      ]
      #if type(ch_parts) == array and ch_parts.len() > 0 [
        #v(7mm)
        #std.block(width: 100%, fill: p.paper, stroke: (left: 3pt + p.primary, rest: 0.6pt + p.line), inset: 13pt, radius: 4pt)[
          #text(font: p.font_title, size: 8.8pt, weight: "bold", fill: p.primary)[ROTEIRO DO CAPÍTULO]
          #v(5pt)
          #for cp in ch_parts [#grid(columns: (46pt, 1fr), gutter: 6pt, box(fill: p.tint, inset: (x: 5pt, y: 2pt), radius: 2.5pt)[#text(font: p.font_title, size: 8pt, weight: "bold", fill: p.primary)[PARTE #cp.at("part_number", default: "")]], std.block(inset: (bottom: 3.5pt))[#render-rich(cp.at("part_title", default: ""), meta: meta)])]
        ]
      ]
    ]
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    box(fill: p.primary, inset: (x: 8pt, y: 3.5pt), radius: 3pt)[#text(font: p.font_title, size: 8.5pt, weight: "bold", fill: white)[PARTE #pt_num]]
    if reading_time != none and reading_time != "" { h(6pt); box(fill: p.tint, stroke: 0.6pt + p.line, inset: (x: 8pt, y: 3.5pt), radius: 3pt)[#text(font: p.font_title, size: 8.5pt, fill: p.muted)[Leitura: #reading_time]] }
    v(6mm)
    set par(justify: false, leading: 0.44em)
    if register_outline {
      show heading: it => text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.heading)[#it.body]
      heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
    } else {
      text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.heading)[#render-rich(pt_title, meta: meta)]
    }
    v(4mm); line(length: 46mm, stroke: 2pt + p.heading_rule)
    if pt_summary != none and pt_summary != "" { v(6mm); set par(justify: true); text(size: 10.6pt)[#render-rich(pt_summary, meta: meta)] }
    if pt_prereqs != none and pt_prereqs != "" {
      v(5mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 2.5pt + p.muted), inset: 10pt, radius: 3pt)[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.muted)[PRÉ-REQUISITOS]#v(2pt)#render-rich(pt_prereqs, meta: meta)
      ]
    }
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(7mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 3pt + p.accent, rest: 0.6pt + p.line), inset: 13pt, radius: 4pt)[
        #text(font: p.font_title, size: 8.8pt, weight: "bold", fill: p.primary)[NESTA PARTE]
        #v(5pt)
        #for (i, sec) in pt_sections.enumerate() [
          #grid(columns: (18pt, 1fr), gutter: 5pt, text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.accent)[#(if i + 1 < 10 { "0" + str(i + 1) } else { str(i + 1) })], std.block(inset: (bottom: 3pt))[#render-rich(sec, meta: meta)])
        ]
      ]
    }
    pagebreak(weak: true)
  }
}

#let render-callout(block, meta) = {
  let p = palette(meta)
  let cm = callout-meta(block.at("kind", default: "nota"), meta)
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())
  std.block(width: 100%, fill: cm.bg, stroke: (left: 3.5pt + cm.color, rest: 0.5pt + p.line), inset: (x: 12pt, y: 10pt), radius: 4pt, breakable: true)[
    #std.block(sticky: true)[
      #text(font: p.font_title, size: 8pt, weight: "bold", fill: cm.color)[#cm.label]
      #if title != none and title != "" [#v(2pt)#text(font: p.font_heading, size: 10.4pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(4pt)
    #set par(justify: false, leading: 0.62em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [#grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { accent-bullet(cm.color, size: 4pt) }, std.block(inset: (bottom: 2.5pt))[#render-rich(format-item-str(item), meta: meta)])]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "")), "")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 5pt, stroke: 0.8pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 11pt, y: 5.5pt), fill: p.code_header_bg, sticky: true)[
      #if title != "" [#text(font: p.font_mono, size: 8pt, weight: "semibold", fill: p.code_text)[#title]#h(1fr)]
      #text(font: p.font_mono, size: 7.8pt, weight: "bold", fill: p.code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 7pt, bottom: 7pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(font: p.font_title, size: 8.5pt, style: "italic", fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_heading, size: 9.4pt, weight: "bold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.55em); #text(size: 9.4pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: if y == 0 { 1.2pt + p.primary } else { 0.5pt + p.line }, bottom: if y == 0 { 1pt + p.primary } else { 0.5pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
        inset: (x: 7pt, y: 6pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, fill: p.paper, stroke: 0.7pt + p.line, inset: 9pt, radius: 5pt)[#align(center)[#render-diagram-graphic(block)]]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }
#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "boa_pratica")
  if m.at("title", default: none) == none { m.insert("title", "Pontos-chave desta parte") }
  render-callout(m, meta)
}
#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, inset: (left: 12pt, y: 6pt), stroke: (left: 2.5pt + p.accent))[
    #text(font: p.font_body, style: "italic", size: 10.4pt, fill: p.heading_muted)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(2pt)#text(font: p.font_title, size: 8.8pt, weight: "semibold", fill: p.muted)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
