// =========================================================================
// gen_04_practical_atlas.typ — Practical Atlas (Idiomas, Saúde, Gastronomia)
// Guia contemporâneo acolhedor, modular, cantos arredondados (6pt–8pt)
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let label = if ch_num != none and pt_num != none { "Módulo " + str(ch_num) + " · Guia " + str(pt_num) } else { "Guia Prático" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_title, size: 8.4pt, fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "semibold", fill: p.secondary)[#label]
      #v(-2pt)#line(length: 100%, stroke: 0.5pt + p.line)
    ],
    footer: [
      #set text(font: p.font_title, size: 8.4pt, fill: p.muted)
      #label#h(1fr)#box(fill: p.tint, inset: (x: 7pt, y: 2pt), radius: 8pt)[#text(weight: "bold", fill: p.primary)[#context counter(page).display()]]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.7em, spacing: 0.9em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: barra vertical arredondada colorida
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true)[
      #box(width: 4.5pt, height: 15pt, fill: p.accent, radius: 2.5pt, baseline: 2.5pt)
      #h(7pt)
      #text(font: p.font_heading, size: 16pt, weight: "bold", fill: p.primary)[#format-heading-title(it)]
    ]
  }
  // H2: destaque cromatico secundario limpo
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 12.6pt, weight: "bold", fill: p.secondary)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 10.8pt, weight: "semibold", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [#set text(font: p.font_title, size: 8.5pt, fill: p.muted); #it]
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
  let alpha = resolve-overlay-alpha(meta, default: 85)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.tint, header: none, footer: none)

  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x - 3mm, y: 14mm))[
    // Pilula de categoria/nivel no topo
    #box(fill: p.primary, inset: (x: 10pt, y: 4pt), radius: 12pt)[
      #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: white)[#upper(edition)]
    ]#if level != none and level != "" [#h(6pt)#box(fill: p.accent, inset: (x: 10pt, y: 4pt), radius: 12pt)[
      #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.ink)[#upper(str(level))]
    ]]

    #v(6mm)
    // Arte em destaque ocupando ~48% da pagina em painel de bordas suaves (8pt)
    #if cover_file != none [
      #std.block(width: 100%, height: dims.height * 0.46, radius: 8pt, stroke: 0.6pt + p.line, clip: true)[
        #place(top + left)[#image(cover_file, width: 100%, height: 100%, fit: "cover")]
        #if alpha > 0 [#place(top + left)[#rect(width: 100%, height: 100%, fill: overlay-color(p.ink, calc.min(alpha, 75)))]]
      ]
    ] else [
      #std.block(width: 100%, height: dims.height * 0.34, radius: 8pt, fill: gradient.linear(p.secondary, p.primary, angle: 130deg), inset: 16pt)[
        #align(bottom + left)[#text(font: p.font_title, size: 11pt, weight: "bold", fill: white)[GUIA PRÁTICO ILUSTRADO]]
      ]
    ]

    #v(7mm)
    // Cartao tipografico claro com promessa pratica e bullets objetivos
    #std.block(width: 100%, fill: p.paper, stroke: 0.6pt + p.line, inset: 16pt, radius: 8pt)[
      #set par(justify: false, leading: 0.36em)
      #text(font: p.font_title, size: dims.cover_title_size - 2pt, weight: "bold", fill: p.primary)[#render-rich(title, meta: meta)]
      #if subtitle != "" [#v(4mm)#set par(leading: 0.54em); #text(font: p.font_body, size: 11.6pt, fill: p.muted)[#render-rich(subtitle, meta: meta)]]
      #if blurb != "" [#v(5mm)#text(font: p.font_body, size: 9.6pt, fill: p.body)[#render-rich(blurb, meta: meta)]]
      #if type(bullets) == array and bullets.len() > 0 [
        #v(5pt)
        #for item in bullets [#grid(columns: (11pt, 1fr), gutter: 5pt, check-dot(p.secondary), std.block(inset: (bottom: 2pt))[#text(font: p.font_title, size: 9.2pt, fill: p.ink)[#render-rich(item, meta: meta)]])]
      ]
      #v(6mm)
      #line(length: 100%, stroke: 0.5pt + p.line)
      #v(4pt)
      #text(font: p.font_title, size: 9.8pt, weight: "semibold", fill: p.primary)[#author]#if date != "" [#h(1fr)#text(size: 9pt, fill: p.muted)[#date]]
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
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 3pt)[#text(font: p.font_heading, size: 11pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3.5pt, weak: true); std.block(below: 2pt)[#text(font: p.font_heading, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  box(fill: p.accent, inset: (x: 10pt, y: 3pt), radius: 10pt)[#text(font: p.font_title, size: 8pt, weight: "bold", fill: p.ink)[MAPA DO GUIA]]
  v(4pt); text(font: p.font_heading, size: 23pt, weight: "bold", fill: p.primary)[Sumário]
  v(7mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.4em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(font: p.font_heading, size: 12pt, weight: "bold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
      else if t == "paragraph" { par[#render-rich(blk.at("text", default: ""), meta: meta)] }
      else if t == "list" { for item in blk.at("items", default: ()) { std.block(inset: (left: 3mm, top: 1.4mm, bottom: 1.4mm))[#render-rich(format-item-str(item), meta: meta)] } }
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
    std.block(width: 100%, fill: p.tint, stroke: 0.7pt + p.line, inset: 16pt, radius: 8pt)[
      #box(fill: p.primary, inset: (x: 10pt, y: 3.5pt), radius: 12pt)[#text(font: p.font_title, size: 8.5pt, weight: "bold", fill: white)[CAPÍTULO #ch_num]]
      #v(5mm)
      #set par(justify: false, leading: 0.4em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 23pt, weight: "bold", fill: p.primary)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 23pt, weight: "bold", fill: p.primary)[#render-rich(ch_title, meta: meta)]
      ]
      #if ch_summary != none and ch_summary != "" [#v(5mm)#set par(justify: true); #text(size: 10.5pt, fill: p.body)[#render-rich(ch_summary, meta: meta)]]
    ]
    if type(ch_objs) == array and ch_objs.len() > 0 {
      v(6mm)
      std.block(width: 100%, fill: p.paper, stroke: 0.8pt + p.secondary, inset: 13pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.secondary)[METAS PRÁTICAS]
        #v(5pt)
        #for obj in ch_objs [#grid(columns: (12pt, 1fr), gutter: 5pt, check-dot(p.secondary), std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(6mm)
      std.block(width: 100%, fill: p.tint, inset: 13pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.primary)[TRILHA DESTE CAPÍTULO]
        #v(5pt)
        #for cp in ch_parts [#grid(columns: (20pt, 1fr), gutter: 6pt, box(fill: p.accent, inset: (x: 5pt, y: 1.5pt), radius: 8pt)[#text(font: p.font_title, size: 8pt, weight: "bold", fill: p.ink)[#cp.at("part_number", default: "")]], std.block(inset: (bottom: 3pt))[#render-rich(cp.at("part_title", default: ""), meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    std.block(width: 100%, fill: p.tint, inset: 16pt, radius: 8pt)[
      #box(fill: p.secondary, inset: (x: 9pt, y: 3pt), radius: 10pt)[#text(font: p.font_title, size: 8.2pt, weight: "bold", fill: white)[#if ch_num != none [CAP. #ch_num · ]PARTE #pt_num]]#if reading_time != none and reading_time != "" [#h(6pt)#box(fill: p.paper, inset: (x: 9pt, y: 3pt), radius: 10pt)[#text(font: p.font_title, size: 8.2pt, fill: p.muted)[Tempo: #reading_time]]]
      #v(5mm)
      #set par(justify: false, leading: 0.42em)
      #if register_outline [
        #show heading: it => text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.primary)[#it.body]
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.primary)[#render-rich(pt_title, meta: meta)]
      ]
      #if pt_summary != none and pt_summary != "" [#v(4mm)#set par(justify: true); #text(size: 10.2pt, fill: p.body)[#render-rich(pt_summary, meta: meta)]]
    ]
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 13pt, radius: 8pt)[
        #text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.primary)[ROTEIRO NUMERADO]
        #v(5pt)
        #for (i, sec) in pt_sections.enumerate() [
          #grid(columns: (20pt, 1fr), gutter: 5pt, box(fill: p.tint, inset: (x: 5pt, y: 1.5pt), radius: 8pt)[#text(font: p.font_title, size: 8pt, weight: "bold", fill: p.primary)[#(i + 1)]], std.block(inset: (bottom: 3pt))[#render-rich(sec, meta: meta)])
        ]
      ]
    }
    pagebreak(weak: true)
  }
}

#let render-callout(block, meta) = {
  let p = palette(meta)
  let raw_k = lower(str(safe(block.at("kind", default: "nota"), "nota")))
  let cm = callout-meta(raw_k, meta)
  let atlas_label = if raw_k == "dica" or raw_k == "boa_pratica" { "DICA PRÁTICA" }
    else if raw_k == "atencao" or raw_k == "erro_comum" { "ATENÇÃO" }
    else if raw_k == "estudo_de_caso" { "EXEMPLO DO DIA A DIA" }
    else { cm.label }
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  std.block(width: 100%, fill: cm.bg, stroke: 0.6pt + p.line, inset: 13pt, radius: 7pt, breakable: true)[
    #std.block(sticky: true)[
      #box(fill: cm.color, inset: (x: 8pt, y: 2.5pt), radius: 10pt)[#text(font: p.font_title, size: 7.5pt, weight: "bold", fill: white)[#atlas_label]]
      #if title != none and title != "" [#v(3pt)#text(font: p.font_heading, size: 10.5pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(4pt)
    #set par(justify: false, leading: 0.64em)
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
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "ficha")), "ficha")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)
  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 7pt, stroke: 0.7pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 11pt, y: 5pt), fill: p.code_header_bg, sticky: true)[
      #text(font: p.font_mono, size: 7.8pt, weight: "semibold", fill: p.code_text)[#title]#h(1fr)#text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: p.code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 6pt, bottom: 6pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(font: p.font_title, size: 8.4pt, fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line, radius: 7pt)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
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
  let inner = std.block(width: 100%, fill: p.paper, stroke: 0.7pt + p.line, inset: 11pt, radius: 8pt)[#align(center)[#render-diagram-graphic(block)]]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

// Checklists tateis bem destacados (ingredientes, treinos, revisoes, rotinas)
#let render-checklist(block, meta) = {
  let p = palette(meta)
  let title = safe(block.at("title", default: "Checklist Prático"), "Checklist Prático")
  let items = block.at("items", default: ())
  std.block(width: 100%, fill: p.tint, stroke: 1.2pt + p.secondary, inset: 13pt, radius: 8pt, breakable: true)[
    #std.block(sticky: true)[
      #box(fill: p.secondary, inset: (x: 8pt, y: 2.5pt), radius: 10pt)[#text(font: p.font_title, size: 7.6pt, weight: "bold", fill: white)[CHECKLIST PRÁTICO]]
      #v(4pt)#text(font: p.font_heading, size: 10.8pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
    ]
    #v(5pt)
    #for item in items [
      #grid(columns: (14pt, 1fr), gutter: 6pt, checkbox-icon(p.secondary), std.block(inset: (bottom: 3.5pt))[#render-rich(format-item-str(item), meta: meta)])
    ]
  ]
}

#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "dica")
  if m.at("title", default: none) == none { m.insert("title", "Resumo para aplicar hoje") }
  render-callout(m, meta)
}

#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, fill: p.tint, inset: 13pt, radius: 8pt)[
    #text(font: p.font_body, style: "italic", size: 10.4pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(3pt)#text(font: p.font_title, size: 8.6pt, weight: "semibold", fill: p.secondary)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
