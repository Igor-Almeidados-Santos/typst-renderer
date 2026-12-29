// =========================================================================
// gen_01_classic_literary.typ — Classic Literary (Edição Literária Clássica)
// Romances, contos, crônicas, biografias narrativas e memórias (0pt)
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_title = meta.at("chapter_title", default: none)
  let right_label = if ch_title != none and ch_title != "" { str(ch_title) } else { "" }
  let h_off = meta.at("_heading_offset", default: 0)

  // Margens classicas generosas para leitura literaria prolongada
  let lit_margin = (
    top: dims.margin.top + 3mm,
    bottom: dims.margin.bottom + 4mm,
    left: dims.margin.left + 4mm,
    right: dims.margin.right + 4mm,
  )

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: lit_margin,
    header: [
      #set text(font: p.font_body, size: 8.2pt, style: "italic", fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#render-rich(right_label, meta: meta)
    ],
    footer: [
      #align(center)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#context counter(page).display()]]
    ],
  )
  set text(font: p.font_body, size: dims.body_size + 0.3pt, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.78em, spacing: 0.95em, first-line-indent: 1.2em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: caixa alta espacada / serifa elegante sem fundos coloridos
  show heading.where(level: 1 + h_off): it => {
    v(9mm, weak: true)
    std.block(sticky: true, width: 100%)[
      #align(center)[
        #text(font: p.font_body, size: 13.5pt, weight: "semibold", tracking: 0.9pt, fill: p.primary)[#upper[#format-heading-title(it)]]
        #v(3pt)#line(length: 20mm, stroke: 0.5pt + p.accent)
      ]
    ]
    v(3mm)
  }
  // H2: discreto em italico serifado
  show heading.where(level: 2 + h_off): it => {
    v(6mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_body, size: 11.8pt, style: "italic", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(4mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_body, size: 10.6pt, style: "italic", fill: p.muted)[#format-heading-title(it)]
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
  let edition = safe(meta.at("edition", default: ""), "")
  let blurb = meta.at("blurb", default: "")
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 70)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.paper, header: none, footer: none)

  // Moldura de filete duplo fino simetrica
  std.block(width: 100%, height: 100%, inset: 12mm)[
    #std.block(width: 100%, height: 100%, stroke: 1.2pt + p.primary, inset: 3pt)[
      #std.block(width: 100%, height: 100%, stroke: 0.45pt + p.primary, inset: (x: 14mm, y: 14mm))[
        #align(center)[
          #text(font: p.font_body, size: 10pt, tracking: 1.2pt, fill: p.muted)[#upper(author)]
          #v(4mm)
          #line(length: 28mm, stroke: 0.6pt + p.accent)
          #v(7mm)
          #set par(justify: false, leading: 0.42em)
          #text(font: p.font_body, size: dims.cover_title_size - 2pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
          #if subtitle != "" [
            #v(4mm)
            #set par(leading: 0.55em)
            #text(font: p.font_body, size: 11.8pt, style: "italic", fill: p.muted)[#render-rich(subtitle, meta: meta)]
          ]
        ]

        #v(10mm)
        #if cover_file != none [
          #align(center)[
            #std.block(width: 82%, height: dims.height * 0.40, stroke: 0.6pt + p.line, clip: true)[
              #place(top + left)[#image(cover_file, width: 100%, height: 100%, fit: "cover")]
              #if alpha > 0 [#place(top + left)[#rect(width: 100%, height: 100%, fill: overlay-color(p.ink, calc.min(alpha, 70)))]]
            ]
          ]
        ] else [
          #v(16mm)
          #align(center)[
            #line(length: 44mm, stroke: 0.8pt + p.primary)
            #v(2pt)#line(length: 24mm, stroke: 0.5pt + p.accent)
          ]
        ]

        #v(1fr)
        #if blurb != "" [
          #align(center)[
            #std.block(width: 86%)[
              #set par(justify: false, leading: 0.65em)
              #text(font: p.font_body, size: 9.6pt, style: "italic", fill: p.muted)[#render-rich(blurb, meta: meta)]
            ]
          ]
          #v(6mm)
        ]
        #align(center)[
          #line(length: 36mm, stroke: 0.5pt + p.line)
          #v(3mm)
          #text(font: p.font_body, size: 8.6pt, tracking: 0.6pt, fill: p.muted)[
            #upper(edition)#if edition != "" and date != "" [ · ]#date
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
  set page(width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin, header: none, footer: [#align(center)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#context counter(page).display()]]])
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 6pt))[#repeat(text(size: 8.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 3pt)[#text(font: p.font_body, size: 10.8pt, weight: "semibold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.8pt, style: "italic", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  align(center)[
    #text(font: p.font_body, size: 20pt, weight: "bold", tracking: 0.8pt, fill: p.primary)[SUMÁRIO]
    #v(3pt)#line(length: 28mm, stroke: 0.8pt + p.accent)
  ]
  v(8mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.5em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(size: 11.2pt, weight: "semibold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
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
  let epigraph = meta.at("epigraph", default: none)
  let epigraph_author = meta.at("epigraph_author", default: none)
  let pt_num = meta.at("part_number", default: none)
  let pt_title = meta.at("part_title", default: none)
  let pt_summary = meta.at("part_summary", default: none)
  let pt_sections = meta.at("part_sections", default: ())
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  // Frontispicio centralizado classico (respeita learning_objectives: [] e show_part_outline: false)
  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    v(28mm)
    align(center)[
      #text(font: p.font_body, size: 10pt, tracking: 1.5pt, fill: p.muted)[CAPÍTULO #ch_num]
      #v(4mm)
      #line(length: 34mm, stroke: 0.8pt + p.primary)
      #v(1.5pt)#line(length: 18mm, stroke: 0.5pt + p.accent)
      #v(7mm)
      #set par(justify: false, leading: 0.45em)
      #if register_outline [
        #show heading: it => text(font: p.font_body, size: 22pt, weight: "bold", fill: p.ink)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_body, size: 22pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
      ]
      #if epigraph != none and epigraph != "" [
        #v(14mm)
        #std.block(width: 76%)[
          #set par(justify: false, leading: 0.65em)
          #text(font: p.font_body, size: 10pt, style: "italic", fill: p.muted)["#render-rich(epigraph, meta: meta)"]
          #if epigraph_author != none and epigraph_author != "" [
            #v(3pt)#align(right)[#text(font: p.font_body, size: 8.8pt, fill: p.muted)[— #epigraph_author]]
          ]
        ]
      ] else if ch_summary != none and ch_summary != "" [
        #v(10mm)
        #std.block(width: 80%)[
          #set par(justify: false, leading: 0.65em)
          #text(font: p.font_body, size: 10pt, style: "italic", fill: p.muted)[#render-rich(ch_summary, meta: meta)]
        ]
      ]
    ]
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    v(22mm)
    align(center)[
      #text(font: p.font_body, size: 9.5pt, tracking: 1.2pt, fill: p.muted)[PARTE #pt_num]
      #v(4mm)
      #set par(justify: false, leading: 0.45em)
      #if register_outline [
        #show heading: it => text(font: p.font_body, size: 18pt, style: "italic", fill: p.ink)[#it.body]
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
      ] else [
        #text(font: p.font_body, size: 18pt, style: "italic", fill: p.ink)[#render-rich(pt_title, meta: meta)]
      ]
      #v(4mm)#line(length: 24mm, stroke: 0.6pt + p.accent)
      #if pt_summary != none and pt_summary != "" [
        #v(8mm)
        #std.block(width: 80%)[#text(font: p.font_body, size: 10pt, style: "italic", fill: p.muted)[#render-rich(pt_summary, meta: meta)]]
      ]
    ]
    if meta.at("show_part_outline", default: false) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(10mm)
      align(center)[
        #std.block(width: 76%, stroke: (top: 0.5pt + p.line, bottom: 0.5pt + p.line), inset: (y: 9pt))[
          #for sec in pt_sections [#std.block(inset: (bottom: 2pt))[#text(size: 9.5pt, fill: p.muted)[#render-rich(sec, meta: meta)]]]
        ]
      ]
    }
    pagebreak(weak: true)
  }
}

// Callout ultra-discreto para notas editoriais e apendices
#let render-callout(block, meta) = {
  let p = palette(meta)
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())
  std.block(width: 100%, stroke: (top: 0.5pt + p.line, bottom: 0.5pt + p.line), inset: (x: 10pt, y: 8pt), radius: 0pt, breakable: true)[
    #if title != none and title != "" [
      #text(font: p.font_body, size: 9.5pt, weight: "semibold", tracking: 0.5pt, fill: p.primary)[#upper[#render-rich(title, meta: meta)]]
      #v(3pt)
    ]
    #set par(justify: true, first-line-indent: 0pt, leading: 0.68em)
    #if body_text != none and body_text != "" [#text(size: 9.6pt, fill: p.muted)[#render-rich(body_text, meta: meta)]]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); text(size: 9.6pt, fill: p.muted)[#render-rich(para, meta: meta)] } }
    #if type(items) == array and items.len() > 0 [
      #v(3pt)
      #for item in items [#std.block(inset: (left: 8pt, bottom: 2pt))[#text(size: 9.4pt, fill: p.muted)[— #render-rich(format-item-str(item), meta: meta)]]]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)
  set text(hyphenate: false)
  std.block(width: 100%, inset: (y: 6pt), radius: 0pt, stroke: (top: 0.6pt + p.code_border, bottom: 0.6pt + p.code_border), fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #render-code-lines(block, meta, code-size: dims.code_size)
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
    let header_cells = columns.map(c => [#set par(justify: false, first-line-indent: 0pt); #text(font: p.font_body, size: 9.2pt, weight: "semibold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, first-line-indent: 0pt); #text(size: 9.2pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: if y == 0 { 0.9pt + p.ink } else { none }, bottom: if y == 0 { 0.6pt + p.ink } else { 0.3pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else { p.table_body_bg },
        inset: (x: 7pt, y: 5.5pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, inset: (y: 8pt))[#align(center)[#render-diagram-graphic(block)]]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = render-callout(block, meta)
#let render-key-takeaways(block, meta) = render-callout(block, meta)

// Citacoes e epigrafes com recuo amplo e assinatura a direita
#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, inset: (left: 18pt, right: 14pt, y: 6pt))[
    #set par(justify: true, first-line-indent: 0pt, leading: 0.72em)
    #text(font: p.font_body, style: "italic", size: 10pt, fill: p.heading_muted)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [
      #v(3pt)
      #align(right)[#text(font: p.font_body, size: 8.8pt, fill: p.muted)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
    ]
  ]
}
