// =========================================================================
// tech_06_systems_dossier.typ — Systems Dossier (Spec / RFC)
// Engenharia crítica, embarcados, IoT, protocolos, alta disponibilidade, RFCs
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let spec_code = if ch_num != none and pt_num != none {
    "SPEC-" + str(ch_num) + "." + str(pt_num)
  } else { "SPEC-DOC" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_mono, size: 7.6pt, fill: p.muted)
      #box(fill: p.primary, inset: (x: 4pt, y: 1.2pt))[#text(fill: p.paper, weight: "bold")[#spec_code]]
      #h(6pt)#render-rich(book_title, meta: meta)
      #h(1fr)#text(fill: p.ink)[RFC \/\/ TECHNICAL DOSSIER]
      #v(-2pt)#line(length: 100%, stroke: 0.7pt + p.line)
    ],
    footer: [
      #line(length: 100%, stroke: 0.6pt + p.line)
      #v(-3pt)
      #set text(font: p.font_mono, size: 7.6pt, fill: p.muted)
      #[#spec_code]
      #h(1fr)
      #text(weight: "bold", fill: p.primary)[P.#context counter(page).display()]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.64em, spacing: 0.84em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: selo retangular invertido a esquerda + linha fina integral (0pt)
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true, width: 100%)[
      #box(fill: p.primary, inset: (x: 5pt, y: 2.5pt), baseline: 1pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.paper)[SEC]
      ]
      #h(6pt)
      #text(font: p.font_heading, size: 15pt, weight: "bold", fill: p.heading)[#format-heading-title(it)]
      #v(-2pt)
      #line(length: 100%, stroke: 0.7pt + p.primary)
    ]
  }
  // H2: marcador monoespacado discreto
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_mono, size: 9pt, weight: "bold", fill: p.accent)[§ ]
      #text(font: p.font_heading, size: 12pt, weight: "bold", fill: p.secondary)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_mono, size: 9.8pt, weight: "semibold", fill: p.heading_muted)[#format-heading-title(it)]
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
  let date = safe(meta.at("date", default: "2026"), "2026")
  let edition = safe(meta.at("edition", default: "Edição 1"), "Edição 1")
  let level = safe(meta.at("level", default: "SPEC"), "SPEC")
  let blurb = meta.at("blurb", default: "")
  let bullets = meta.at("bullets", default: ())
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 110)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.paper, header: none, footer: none)

  std.block(width: 100%, height: 100%, inset: (x: dims.cover_margin_x, y: 15mm))[
    // Grade de ficha tecnica no topo (level, edition, date)
    #std.block(width: 100%, stroke: 0.8pt + p.ink)[
      #grid(
        columns: (1fr, 1fr, 1fr),
        std.block(width: 100%, inset: 7pt, stroke: (right: 0.7pt + p.ink))[
          #text(font: p.font_mono, size: 7pt, fill: p.muted)[CLASSIFICAÇÃO]
          #v(1pt)
          #text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.primary)[#upper(str(level))]
        ],
        std.block(width: 100%, inset: 7pt, stroke: (right: 0.7pt + p.ink))[
          #text(font: p.font_mono, size: 7pt, fill: p.muted)[REVISÃO]
          #v(1pt)
          #text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.ink)[#upper(edition)]
        ],
        std.block(width: 100%, inset: 7pt)[
          #text(font: p.font_mono, size: 7pt, fill: p.muted)[DATA]
          #v(1pt)
          #text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.ink)[#date]
        ],
      )
    ]

    #v(8mm)
    // Arte emoldurada em retangulo limpo no centro
    #if cover_file != none [
      #std.block(width: 100%, height: dims.height * 0.36, stroke: 0.8pt + p.ink, clip: true)[
        #place(top + left)[#image(cover_file, width: 100%, height: 100%, fit: "cover")]
        #if alpha > 0 [#place(top + left)[#rect(width: 100%, height: 100%, fill: overlay-color(p.ink, calc.min(alpha, 95)))]]
      ]
    ] else [
      #std.block(width: 100%, height: dims.height * 0.24, fill: p.tint, stroke: 0.8pt + p.ink, inset: 12pt)[
        #align(center + horizon)[
          #text(font: p.font_mono, size: 11pt, weight: "bold", fill: p.primary)[SYSTEMS ARCHITECTURE SPECIFICATION \/\/ DOSSIER]
        ]
      ]
    ]

    #v(9mm)
    #line(length: 100%, stroke: 1.6pt + p.primary)
    #v(5mm)
    #set par(justify: false, leading: 0.36em)
    #text(font: p.font_title, size: dims.cover_title_size - 2pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
    #if subtitle != "" [
      #v(4mm)
      #set par(leading: 0.52em)
      #text(font: p.font_body, size: 11.8pt, fill: p.muted)[#render-rich(subtitle, meta: meta)]
    ]
    #v(5mm)
    #line(length: 100%, stroke: 0.7pt + p.line)
    #v(3mm)
    #text(font: p.font_mono, size: 9pt, weight: "bold", fill: p.primary)[AUTOR: ]#text(font: p.font_title, size: 9.5pt, fill: p.ink)[#author]

    #v(1fr)
    #if blurb != "" or (type(bullets) == array and bullets.len() > 0) [
      #std.block(width: 100%, fill: p.tint, stroke: (top: 1.5pt + p.accent, rest: 0.6pt + p.line), inset: 10pt)[
        #text(font: p.font_mono, size: 7.6pt, weight: "bold", fill: p.primary)[RESUMO DA ESPECIFICAÇÃO]
        #if blurb != "" [#v(3pt)#text(font: p.font_body, size: 9.4pt, fill: p.body)[#render-rich(blurb, meta: meta)]]
        #if type(bullets) == array and bullets.len() > 0 [
          #v(4pt)
          #for (i, item) in bullets.enumerate() [
            #grid(
              columns: (18pt, 1fr),
              gutter: 4pt,
              text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[#(if i + 1 < 10 { "0" + str(i + 1) } else { str(i + 1) })],
              std.block(inset: (bottom: 1.5pt))[#text(font: p.font_title, size: 9pt, fill: p.ink)[#render-rich(item, meta: meta)]],
            )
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
    footer: [#line(length: 100%, stroke: 0.6pt + p.line)#v(-3pt)#set text(font: p.font_mono, size: 7.8pt, fill: p.muted); #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "bold", fill: p.primary)[P.#context counter(page).display()]],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 4pt))[#repeat(text(font: p.font_mono, size: 7.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(8pt, weak: true); std.block(below: 2.5pt)[#text(font: p.font_mono, size: 10pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_heading, size: 9.5pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 8.9pt, fill: p.muted)[#it]] }

  text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[RFC \/\/ TABLE OF CONTENTS]
  v(2pt); text(font: p.font_heading, size: 21pt, weight: "bold", fill: p.ink)[Sumário]
  v(3pt); line(length: 100%, stroke: 1.2pt + p.primary); v(6mm)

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

  // Ficha tecnica retangular bipartida: coluna esquerda primary + coluna direita titulo/resumo/metas
  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    let ch_str = if type(ch_num) == int and ch_num < 10 { "0" + str(ch_num) } else { str(ch_num) }

    std.block(width: 100%, stroke: 0.8pt + p.ink)[
      #grid(
        columns: (34mm, 1fr),
        std.block(width: 100%, fill: p.primary, inset: 12pt)[
          #text(font: p.font_mono, size: 7.5pt, weight: "bold", fill: p.accent)[SEÇÃO SPEC]
          #v(4pt)
          #text(font: p.font_mono, size: 38pt, weight: "bold", fill: p.paper)[#ch_str]
        ],
        std.block(width: 100%, inset: 12pt)[
          #text(font: p.font_mono, size: 7.8pt, fill: p.muted)[CAPÍTULO #ch_str]
          #v(3pt)
          #set par(justify: false, leading: 0.42em)
          #if register_outline [
            #show heading: it => text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.ink)[#it.body]
            #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
          ] else [
            #text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
          ]
          #if ch_summary != none and ch_summary != "" [
            #v(5pt)#line(length: 100%, stroke: 0.6pt + p.line)#v(5pt)
            #set par(justify: true)
            #text(font: p.font_body, size: 10pt, fill: p.body)[#render-rich(ch_summary, meta: meta)]
          ]
        ],
      )
    ]

    if type(ch_objs) == array and ch_objs.len() > 0 {
      v(7mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 3pt + p.primary, rest: 0.6pt + p.line), inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.primary)[REQUISITOS & METAS INDEXADAS]
        #v(5pt)
        #for (i, obj) in ch_objs.enumerate() [
          #grid(columns: (24pt, 1fr), gutter: 5pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[R#(ch_num).#(i + 1)], std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])
        ]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(7mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.ink)[ÍNDICE DE SUBSEÇÕES DO CAPÍTULO]
        #v(5pt)
        #for cp in ch_parts [
          #grid(columns: (42pt, 1fr), gutter: 6pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.primary)[#(ch_num).#cp.at("part_number", default: "")], std.block(inset: (bottom: 2.5pt))[#render-rich(cp.at("part_title", default: ""), meta: meta)])
        ]
      ]
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    std.block(width: 100%, stroke: 0.8pt + p.ink)[
      #grid(
        columns: (28mm, 1fr),
        std.block(width: 100%, fill: p.primary, inset: 10pt)[
          #text(font: p.font_mono, size: 7pt, fill: p.accent)[PARTE]
          #v(2pt)
          #text(font: p.font_mono, size: 28pt, weight: "bold", fill: p.paper)[#pt_num]
        ],
        std.block(width: 100%, inset: 10pt)[
          #if reading_time != none and reading_time != "" [#text(font: p.font_mono, size: 7.5pt, fill: p.muted)[ESTIMATIVA: #reading_time]#v(3pt)]
          #set par(justify: false, leading: 0.44em)
          #if register_outline [
            #show heading: it => text(font: p.font_heading, size: 17.5pt, weight: "bold", fill: p.ink)[#it.body]
            #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
          ] else [
            #text(font: p.font_heading, size: 17.5pt, weight: "bold", fill: p.ink)[#render-rich(pt_title, meta: meta)]
          ]
          #if pt_summary != none and pt_summary != "" [#v(4pt)#set par(justify: true); #text(size: 9.8pt, fill: p.body)[#render-rich(pt_summary, meta: meta)]]
        ],
      )
    ]
    if pt_prereqs != none and pt_prereqs != "" {
      v(5mm)
      std.block(width: 100%, fill: p.tint, stroke: 0.6pt + p.line, inset: 9pt)[
        #text(font: p.font_mono, size: 7.8pt, weight: "bold", fill: p.muted)[PRÉ-REQUISITOS: ]#render-rich(pt_prereqs, meta: meta)
      ]
    }
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 11pt)[
        #text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.primary)[SEÇÕES DESTA ESPECIFICAÇÃO]
        #v(5pt)
        #for (i, sec) in pt_sections.enumerate() [
          #grid(columns: (22pt, 1fr), gutter: 5pt, text(font: p.font_mono, size: 8pt, weight: "bold", fill: p.accent)[#(if i + 1 < 10 { "0" + str(i + 1) } else { str(i + 1) })], std.block(inset: (bottom: 2.5pt))[#render-rich(sec, meta: meta)])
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

  // Nota de Especificacao: borda fina integral + faixa esquerda espessa, 0pt
  std.block(
    width: 100%,
    fill: cm.bg,
    stroke: (left: 4pt + cm.color, top: 0.6pt + p.line, right: 0.6pt + p.line, bottom: 0.6pt + p.line),
    inset: (x: 11pt, y: 9pt),
    radius: 0pt,
    breakable: true,
  )[
    #std.block(sticky: true)[
      #text(font: p.font_mono, size: 7.6pt, weight: "bold", fill: cm.color)[SPEC NOTE \/\/ #cm.label]
      #if title != none and title != "" [#v(2pt)#text(font: p.font_heading, size: 10pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(3pt)
    #set par(justify: false, leading: 0.6em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [
        #grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { accent-bullet(cm.color, size: 3.5pt) }, std.block(inset: (bottom: 2pt))[#render-rich(format-item-str(item), meta: meta)])
      ]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "spec-listing")), "spec-listing")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 0pt, stroke: 0.8pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 10pt, y: 4.5pt), fill: p.code_header_bg, stroke: (bottom: 0.6pt + p.code_border), sticky: true)[
      #text(font: p.font_mono, size: 7.6pt, weight: "semibold", fill: p.code_text)[#title]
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
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.5em); #text(size: 8.9pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    // Grade completa fina voltada a protocolos e benchmarks
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: 0.6pt + p.line,
        fill: (x, y) => if y == 0 { p.table_header_bg } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
        inset: (x: 6pt, y: 5pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, fill: p.paper, stroke: 0.7pt + p.ink, inset: 10pt, radius: 0pt)[
    #align(center)[#render-diagram-graphic(block)]
  ]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }
#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "boa_pratica")
  if m.at("title", default: none) == none { m.insert("title", "Invariantes da especificação") }
  render-callout(m, meta)
}
#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, fill: p.tint, inset: (x: 11pt, y: 6pt), stroke: (left: 2.5pt + p.primary, rest: 0.5pt + p.line))[
    #text(font: p.font_body, style: "italic", size: 9.8pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(2pt)#text(font: p.font_mono, size: 7.8pt, fill: p.muted)[REF \/\/ #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
