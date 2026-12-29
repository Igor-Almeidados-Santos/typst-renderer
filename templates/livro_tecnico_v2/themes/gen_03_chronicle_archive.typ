// =========================================================================
// gen_03_chronicle_archive.typ — Chronicle Archive (História, Filosofia, Ensaios)
// Princeton University Press — erudição, corpo serifado, filetes duplos (0pt–1pt)
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let ch_title = meta.at("chapter_title", default: none)
  let label = if ch_num != none and ch_title != none { "Cap. " + str(ch_num) + " — " + str(ch_title) } else { "" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_body, size: 8.4pt, style: "italic", fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#render-rich(label, meta: meta)
      #v(-2pt)#line(length: 100%, stroke: 0.5pt + p.line)
    ],
    footer: [
      #line(length: 100%, stroke: 0.4pt + p.line)
      #v(-3pt)
      #align(center)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#context counter(page).display()]]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.72em, spacing: 0.92em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: filete fino integral abaixo
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true, width: 100%)[
      #text(font: p.font_body, size: 15.5pt, weight: "bold", fill: p.primary)[#format-heading-title(it)]
      #v(-2pt)#line(length: 100%, stroke: 0.6pt + p.primary)
    ]
  }
  // H2: semibold secundario
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 12.2pt, weight: "semibold", fill: p.secondary)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_body, size: 10.8pt, style: "italic", weight: "semibold", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [#set text(font: p.font_body, size: 8.6pt, style: "italic", fill: p.muted); #align(center)[#it]]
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
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 95)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.paper, header: none, footer: none)

  // Composicao editorial solene sobre brand_paper com cabecalho fino, janela emoldurada e rodape com filete duplo
  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x, y: 16mm))[
    #line(length: 100%, stroke: 0.8pt + p.primary)
    #v(3pt)
    #text(font: p.font_title, size: 8.2pt, tracking: 0.7pt, fill: p.muted)[#upper(edition)]#if level != none and level != "" [#h(1fr)#text(font: p.font_title, size: 8.2pt, fill: p.secondary)[#upper(str(level))]]
    #v(3pt)
    #line(length: 100%, stroke: 0.4pt + p.line)

    #v(8mm)
    #if cover_file != none [
      #std.block(width: 100%, height: dims.height * 0.42, stroke: 1pt + p.primary, inset: 3pt)[
        #std.block(width: 100%, height: 100%, stroke: 0.4pt + p.line, clip: true)[
          #place(top + left)[#image(cover_file, width: 100%, height: 100%, fit: "cover")]
          #if alpha > 0 [#place(top + left)[#rect(width: 100%, height: 100%, fill: overlay-color(p.ink, calc.min(alpha, 80)))]]
        ]
      ]
    ] else [
      #std.block(width: 100%, height: dims.height * 0.30, fill: p.tint, stroke: 0.8pt + p.primary, inset: 14pt)[
        #align(center + horizon)[#text(font: p.font_body, size: 12pt, style: "italic", fill: p.primary)[CHRONICLE ARCHIVE \/\/ MONOGRAFIA]]
      ]
    ]

    #v(1fr)
    // Rodape tipografico com filete duplo
    #line(length: 100%, stroke: 1.4pt + p.primary)
    #v(2pt)#line(length: 100%, stroke: 0.5pt + p.accent)
    #v(6mm)
    #set par(justify: false, leading: 0.4em)
    #text(font: p.font_body, size: dims.cover_title_size - 2pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
    #if subtitle != "" [
      #v(4mm)#set par(leading: 0.55em)
      #text(font: p.font_body, size: 12pt, style: "italic", fill: p.muted)[#render-rich(subtitle, meta: meta)]
    ]
    #if blurb != "" [
      #v(5mm)#text(font: p.font_body, size: 9.6pt, fill: p.body)[#render-rich(blurb, meta: meta)]
    ]
    #v(6mm)
    #text(font: p.font_title, size: 10.5pt, weight: "semibold", tracking: 0.5pt, fill: p.primary)[#upper(author)]#if date != "" [#h(1fr)#text(font: p.font_body, size: 9.6pt, fill: p.muted)[#date]]
  ]
  pagebreak(weak: true)
}

#let render-toc(meta, content) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  set page(width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin, header: none, footer: [#align(center)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#context counter(page).display()]]])
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[#repeat(text(size: 8.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 2.5pt)[#text(font: p.font_body, size: 10.8pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  text(font: p.font_body, size: 22pt, weight: "bold", fill: p.primary)[Sumário]
  v(2pt); line(length: 100%, stroke: 1.2pt + p.primary); v(1.5pt); line(length: 100%, stroke: 0.45pt + p.accent); v(6mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.5em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(size: 11.5pt, weight: "bold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
      else if t == "paragraph" { par[#render-rich(blk.at("text", default: ""), meta: meta)] }
      else if t == "list" { for item in blk.at("items", default: ()) { std.block(inset: (left: 4mm, top: 1.2mm, bottom: 1.2mm))[#render-rich(format-item-str(item), meta: meta)] } }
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
  let ch_parts = meta.at("chapter_parts", default: ())
  let pt_num = meta.at("part_number", default: none)
  let pt_title = meta.at("part_title", default: none)
  let pt_summary = meta.at("part_summary", default: none)
  let pt_sections = meta.at("part_sections", default: ())
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    let ch_str = if type(ch_num) == int and ch_num < 10 { "0" + str(ch_num) } else { str(ch_num) }
    v(10mm)
    text(font: p.font_body, size: 38pt, weight: "bold", fill: p.primary)[#ch_str]
    v(2pt); line(length: 100%, stroke: 1.2pt + p.primary); v(1.5pt); line(length: 100%, stroke: 0.45pt + p.accent)
    v(7mm)
    set par(justify: false, leading: 0.42em)
    if register_outline {
      show heading: it => text(font: p.font_body, size: 23pt, weight: "bold", fill: p.ink)[#it.body]
      heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
    } else {
      text(font: p.font_body, size: 23pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
    }
    if ch_summary != none and ch_summary != "" {
      v(8mm)
      std.block(width: 100%, stroke: (left: 1.8pt + p.primary), inset: (left: 12pt, y: 4pt))[
        #set par(justify: true)
        #text(font: p.font_body, size: 10.6pt, fill: p.body)[#render-rich(ch_summary, meta: meta)]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(8mm)
      text(font: p.font_title, size: 8.2pt, weight: "bold", tracking: 0.5pt, fill: p.muted)[PARTES DESTE ENSAIO]
      v(4pt)
      for cp in ch_parts {
        std.block(inset: (bottom: 2.5pt))[#text(weight: "bold", fill: p.primary)[Parte #cp.at("part_number", default: "") — ]#render-rich(cp.at("part_title", default: ""), meta: meta)]
      }
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    v(8mm)
    text(font: p.font_title, size: 8.8pt, tracking: 0.6pt, fill: p.muted)[PARTE #pt_num]
    v(3mm)
    set par(justify: false, leading: 0.44em)
    if register_outline {
      show heading: it => text(font: p.font_body, size: 19pt, weight: "bold", fill: p.primary)[#it.body]
      heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
    } else {
      text(font: p.font_body, size: 19pt, weight: "bold", fill: p.primary)[#render-rich(pt_title, meta: meta)]
    }
    v(3mm); line(length: 44mm, stroke: 0.8pt + p.primary); v(1.2pt); line(length: 26mm, stroke: 0.45pt + p.accent)
    if pt_summary != none and pt_summary != "" {
      v(6mm)
      std.block(width: 100%, stroke: (left: 1.5pt + p.secondary), inset: (left: 11pt, y: 3pt))[
        #set par(justify: true)
        #text(style: "italic", size: 10.2pt, fill: p.muted)[#render-rich(pt_summary, meta: meta)]
      ]
    }
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(7mm)
      std.block(width: 100%, stroke: (top: 0.6pt + p.line, bottom: 0.6pt + p.line), inset: (y: 9pt))[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.primary)[NESTA PARTE]
        #v(4pt)
        #for (i, sec) in pt_sections.enumerate() [#std.block(inset: (bottom: 2.5pt))[#text(font: p.font_body, weight: "bold", fill: p.accent)[#(i + 1). ]#render-rich(sec, meta: meta)]]
      ]
    }
    pagebreak(weak: true)
  }
}

#let render-callout(block, meta) = {
  let p = palette(meta)
  let raw_k = lower(str(safe(block.at("kind", default: "nota"), "nota")))
  let cm = callout-meta(raw_k, meta)
  let arch_label = if raw_k == "estudo_de_caso" { "DOCUMENTO PRIMÁRIO" }
    else if raw_k == "modelo_mental" or raw_k == "nota" { "CONTEXTO HISTÓRICO" }
    else if raw_k == "problema" or raw_k == "erro_comum" or raw_k == "tradeoff" { "CONTROVÉRSIA" }
    else { cm.label }
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  std.block(width: 100%, fill: p.tint, stroke: (left: 2.5pt + cm.color, top: 0.5pt + p.line, bottom: 0.5pt + p.line), inset: (x: 12pt, y: 9pt), radius: 1pt, breakable: true)[
    #std.block(sticky: true)[
      #text(font: p.font_title, size: 7.8pt, weight: "bold", tracking: 0.4pt, fill: cm.color)[#arch_label]
      #if title != none and title != "" [#v(2pt)#text(font: p.font_body, size: 10.4pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(3pt)
    #set par(justify: true, leading: 0.65em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [#grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { accent-bullet(cm.color, size: 3.5pt) }, std.block(inset: (bottom: 2pt))[#render-rich(format-item-str(item), meta: meta)])]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "transcricao")), "transcricao")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)
  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 1pt, stroke: 0.7pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 10pt, y: 4.5pt), fill: p.code_header_bg, sticky: true)[
      #text(font: p.font_mono, size: 7.8pt, fill: p.code_text)[#title]#h(1fr)#text(font: p.font_mono, size: 7.4pt, fill: p.code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 6pt, bottom: 6pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(size: 8.4pt, style: "italic", fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.5pt + p.line)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_body, size: 9.2pt, weight: "bold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.55em); #text(size: 9.2pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    // Tabelas booktabs
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: if y == 0 { 1.1pt + p.ink } else { none }, bottom: if y == 0 { 0.7pt + p.ink } else { 0.35pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else { p.table_body_bg },
        inset: (x: 7pt, y: 5.5pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

// Diagramas SVG como linhas do tempo e mapas conceituais entre filetes
#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, stroke: (top: 1pt + p.primary, bottom: 1pt + p.primary), inset: (y: 10pt))[
    #align(center)[#render-diagram-graphic(block)]
  ]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }
#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "boa_pratica")
  if m.at("title", default: none) == none { m.insert("title", "Síntese analítica") }
  render-callout(m, meta)
}

// Citacoes de fontes primarias com barra lateral dupla e referencia a direita
#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, stroke: (left: 1.4pt + p.primary), inset: (left: 2.5pt))[
    #std.block(width: 100%, stroke: (left: 0.7pt + p.accent), inset: (left: 11pt, right: 8pt, y: 5pt))[
      #text(font: p.font_body, style: "italic", size: 10.2pt, fill: p.heading_muted)["#render-rich(block.at("text", default: ""), meta: meta)"]
      #if author != none or source != none [
        #v(3pt)#align(right)[#text(font: p.font_body, size: 8.8pt, fill: p.muted)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
      ]
    ]
  ]
}
