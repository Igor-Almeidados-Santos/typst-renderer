// =========================================================================
// tech_09_product_studio.typ — Product & Frontend Studio (Editorial Tech)
// Stripe Press / Smashing Magazine / A Book Apart — cantos suaves (8pt)
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let label = if ch_num != none and pt_num != none { "Cap. " + str(ch_num) + " · Parte " + str(pt_num) } else { "" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_title, size: 8.4pt, fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "medium", fill: p.primary)[#label]
      #v(-2pt)#line(length: 100%, stroke: 0.45pt + p.line)
    ],
    footer: [
      #set text(font: p.font_title, size: 8.4pt, fill: p.muted)
      #label#h(1fr)#box(fill: p.tint, inset: (x: 7pt, y: 2pt), radius: 8pt)[#text(weight: "bold", fill: p.primary)[#context counter(page).display()]]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.72em, spacing: 0.95em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1 amplo com sublinha curta bicolor (primary + accent)
  show heading.where(level: 1 + h_off): it => {
    v(8mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 17.5pt, weight: "bold", fill: p.ink)[#format-heading-title(it)]
      #v(1pt)
      #box(width: 24mm, height: 2.5pt, fill: p.primary, radius: 1.5pt)#h(2pt)#box(width: 10mm, height: 2.5pt, fill: p.accent, radius: 1.5pt)
    ]
  }
  // H2 limpo em cor secundaria sem caixas pesadas
  show heading.where(level: 2 + h_off): it => {
    v(5.5mm, weak: true)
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
  show figure.caption: it => [#set text(font: p.font_title, size: 8.6pt, fill: p.muted); #it]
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
  let alpha = resolve-overlay-alpha(meta, default: 100)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.paper, header: none, footer: none)

  // Split Poster contemporaneo equilibrado com arte emoldurada em cantos arredondados (8pt)
  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x, y: 16mm))[
    #box(fill: p.tint, stroke: 0.7pt + p.line, inset: (x: 10pt, y: 4pt), radius: 10pt)[
      #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.primary)[#upper(edition)]
    ]#if level != none and level != "" [#h(6pt)#box(fill: p.accent, inset: (x: 10pt, y: 4pt), radius: 10pt)[
      #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.ink)[#upper(str(level))]
    ]]

    #v(7mm)
    #if cover_file != none [
      #std.block(width: 100%, height: dims.height * 0.40, radius: 8pt, stroke: 0.6pt + p.line, clip: true)[
        #place(top + left)[#image(cover_file, width: 100%, height: 100%, fit: "cover")]
        #if alpha > 0 [#place(top + left)[#rect(width: 100%, height: 100%, fill: overlay-color(p.ink, calc.min(alpha, 85)))]]
      ]
    ] else [
      #std.block(width: 100%, height: dims.height * 0.30, radius: 8pt, fill: gradient.linear(p.primary, p.secondary, angle: 120deg), inset: 16pt)[
        #align(bottom + left)[#text(font: p.font_title, size: 11pt, weight: "bold", fill: white)[PRODUCT & FRONTEND STUDIO]]
      ]
    ]

    #v(9mm)
    #set par(justify: false, leading: 0.35em)
    #text(font: p.font_title, size: dims.cover_title_size, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
    #if subtitle != "" [#v(4mm)#set par(leading: 0.55em); #text(font: p.font_body, size: 12.2pt, fill: p.muted)[#render-rich(subtitle, meta: meta)]]
    #v(6mm)
    #text(font: p.font_title, size: 10.8pt, weight: "semibold", fill: p.primary)[#author]#if date != "" [#h(8pt)#text(size: 9.8pt, fill: p.muted)[· #date]]

    #v(1fr)
    #if blurb != "" or (type(bullets) == array and bullets.len() > 0) [
      #std.block(width: 100%, fill: p.tint, inset: 14pt, radius: 8pt)[
        #if blurb != "" [#text(font: p.font_body, size: 9.8pt, fill: p.body)[#render-rich(blurb, meta: meta)]]
        #if type(bullets) == array and bullets.len() > 0 [
          #v(5pt)
          #for item in bullets [#grid(columns: (11pt, 1fr), gutter: 5pt, check-dot(p.accent), std.block(inset: (bottom: 2.5pt))[#text(font: p.font_title, size: 9.3pt, fill: p.ink)[#render-rich(item, meta: meta)]])]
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
    footer: [#set text(font: p.font_title, size: 8.4pt, fill: p.muted); #render-rich(book_title, meta: meta)#h(1fr)#box(fill: p.tint, inset: (x: 7pt, y: 2pt), radius: 8pt)[#text(weight: "bold", fill: p.primary)[#context counter(page).display()]]],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[#repeat(text(size: 8.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(10pt, weak: true); std.block(below: 3pt)[#text(font: p.font_heading, size: 11pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3.5pt, weak: true); std.block(below: 2pt)[#text(font: p.font_heading, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  box(fill: p.tint, inset: (x: 9pt, y: 3pt), radius: 10pt)[#text(font: p.font_title, size: 8pt, weight: "bold", fill: p.primary)[CONTEÚDO]]
  v(4pt); text(font: p.font_heading, size: 24pt, weight: "bold", fill: p.ink)[Sumário]
  v(7mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.4em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(font: p.font_heading, size: 12pt, weight: "bold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
      else if t == "paragraph" { par[#render-rich(blk.at("text", default: ""), meta: meta)] }
      else if t == "list" { for item in blk.at("items", default: ()) { std.block(inset: (left: 3mm, top: 1.5mm, bottom: 1.5mm))[#render-rich(format-item-str(item), meta: meta)] } }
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
  let pt_sections = meta.at("part_sections", default: ())
  let reading_time = meta.at("reading_time", default: none)
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    std.block(width: 100%, fill: p.tint, inset: 18pt, radius: 8pt)[
      #box(fill: p.primary, inset: (x: 10pt, y: 3.5pt), radius: 10pt)[#text(font: p.font_title, size: 8.5pt, weight: "bold", fill: white)[CAPÍTULO #ch_num]]
      #v(6mm)
      #set par(justify: false, leading: 0.38em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 24pt, weight: "bold", fill: p.ink)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 24pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
      ]
      #if ch_summary != none and ch_summary != "" [#v(6mm)#set par(justify: true); #text(size: 10.6pt, fill: p.muted)[#render-rich(ch_summary, meta: meta)]]
    ]
    if type(ch_objs) == array and ch_objs.len() > 0 {
      v(7mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 14pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.6pt, weight: "bold", fill: p.secondary)[O QUE VOCÊ VAI CONSTRUIR]
        #v(5pt)
        #for obj in ch_objs [#grid(columns: (11pt, 1fr), gutter: 5pt, check-dot(p.accent), std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(7mm)
      std.block(width: 100%, fill: p.tint, inset: 14pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.6pt, weight: "bold", fill: p.primary)[ROTEIRO DO CAPÍTULO]
        #v(5pt)
        #for cp in ch_parts [#grid(columns: (11pt, 1fr), gutter: 6pt, check-dot(p.primary), std.block(inset: (bottom: 3pt))[#text(weight: "semibold")[Parte #cp.at("part_number", default: ""): ]#render-rich(cp.at("part_title", default: ""), meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    let pill_text = if ch_num != none { "CAPÍTULO " + str(ch_num) + " · PARTE " + str(pt_num) } else { "PARTE " + str(pt_num) }
    std.block(width: 100%, fill: p.tint, inset: 18pt, radius: 8pt)[
      #box(fill: p.primary, inset: (x: 10pt, y: 3.5pt), radius: 10pt)[#text(font: p.font_title, size: 8.2pt, weight: "bold", fill: white)[#pill_text]]#if reading_time != none and reading_time != "" [#h(6pt)#box(fill: p.paper, inset: (x: 9pt, y: 3.5pt), radius: 10pt)[#text(font: p.font_title, size: 8.2pt, fill: p.muted)[#reading_time]]]
      #v(6mm)
      #set par(justify: false, leading: 0.4em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 21pt, weight: "bold", fill: p.ink)[#it.body]
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 21pt, weight: "bold", fill: p.ink)[#render-rich(pt_title, meta: meta)]
      ]
      #if pt_summary != none and pt_summary != "" [#v(5mm)#set par(justify: true); #text(size: 10.4pt, fill: p.muted)[#render-rich(pt_summary, meta: meta)]]
    ]
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(7mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 14pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.6pt, weight: "bold", fill: p.primary)[NESTA PARTE]
        #v(5pt)
        #for sec in pt_sections [#grid(columns: (11pt, 1fr), gutter: 5pt, check-dot(p.accent), std.block(inset: (bottom: 3pt))[#render-rich(sec, meta: meta)])]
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

  // Cartao arredondado (8pt) com etiqueta em pilula no topo
  std.block(width: 100%, fill: cm.bg, stroke: 0.6pt + p.line, inset: 14pt, radius: 8pt, breakable: true)[
    #std.block(sticky: true)[
      #box(fill: cm.color, inset: (x: 8pt, y: 2.5pt), radius: 10pt)[#text(font: p.font_title, size: 7.5pt, weight: "bold", fill: white)[#cm.label]]
      #if title != none and title != "" [#v(4pt)#text(font: p.font_heading, size: 10.8pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(4pt)
    #set par(justify: false, leading: 0.65em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [#grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { check-dot(cm.color) }, std.block(inset: (bottom: 2.5pt))[#render-rich(format-item-str(item), meta: meta)])]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "ts")), "ts")
  let title = safe(block.at("title", default: block.at("filename", default: "")), "")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 8pt, stroke: 0.7pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 13pt, y: 6pt), fill: p.code_header_bg, sticky: true)[
      #if title != "" [#text(font: p.font_mono, size: 8pt, weight: "semibold", fill: p.code_text)[#title]#h(1fr)]
      #box(fill: overlay-color(p.paper, 24), inset: (x: 6pt, y: 1.5pt), radius: 6pt)[#text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: p.code_header_text)[#upper(str(lang))]]
    ]
    #std.block(width: 100%, inset: (top: 8pt, bottom: 8pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(font: p.font_title, size: 8.5pt, fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line, radius: 8pt)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_heading, size: 9.4pt, weight: "bold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.56em); #text(size: 9.4pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: none, bottom: 0.5pt + p.line, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
        inset: (x: 8pt, y: 7pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, fill: p.paper, stroke: 0.7pt + p.line, inset: 12pt, radius: 8pt)[#align(center)[#render-diagram-graphic(block)]]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }

// Cartao contrastado de leitura agradavel
#let render-key-takeaways(block, meta) = {
  let p = palette(meta)
  let title = safe(block.at("title", default: "Principais aprendizados"), "Principais aprendizados")
  let body_text = block.at("text", default: none)
  let items = block.at("items", default: ())
  std.block(width: 100%, fill: p.primary, inset: 15pt, radius: 8pt, breakable: true)[
    #box(fill: p.accent, inset: (x: 8pt, y: 2pt), radius: 10pt)[#text(font: p.font_title, size: 7.5pt, weight: "bold", fill: p.ink)[KEY TAKEAWAYS]]
    #v(4pt)#text(font: p.font_heading, size: 11pt, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]
    #if body_text != none and body_text != "" [#v(4pt)#text(font: p.font_body, size: 9.8pt, fill: p.tint)[#render-rich(body_text, meta: meta, dark: true)]]
    #if type(items) == array and items.len() > 0 [
      #v(5pt)
      #for item in items [#grid(columns: (11pt, 1fr), gutter: 5pt, check-dot(p.accent), std.block(inset: (bottom: 2.5pt))[#text(font: p.font_title, size: 9.5pt, fill: white)[#render-rich(format-item-str(item), meta: meta, dark: true)]])]
    ]
  ]
}

#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, fill: p.tint, inset: 14pt, radius: 8pt)[
    #text(font: p.font_body, style: "italic", size: 10.6pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(3pt)#text(font: p.font_title, size: 8.8pt, weight: "semibold", fill: p.primary)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
