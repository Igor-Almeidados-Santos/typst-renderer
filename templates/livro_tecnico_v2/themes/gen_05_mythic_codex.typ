// =========================================================================
// gen_05_mythic_codex.typ — Mythic Codex (Fantasia Épica, Sci-Fi, Worldbuilding)
// Códice de colecionador Deluxe — cantos vivos (0pt), filetes duplos, losangos
// =========================================================================

#import "helpers.typ": *

#let _diamond(color, size: 5pt) = box(baseline: 0.5pt)[
  #rotate(45deg, reflow: true)[#rect(width: size, height: size, fill: color)]
]

#let _ornament-divider(p, width: 52mm) = align(center)[
  #grid(
    columns: (1fr, auto, 1fr),
    gutter: 6pt,
    align: horizon,
    line(length: width / 2, stroke: 0.7pt + p.accent),
    _diamond(p.accent, size: 5pt),
    line(length: width / 2, stroke: 0.7pt + p.accent),
  )
]

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_title = meta.at("chapter_title", default: none)
  let right_label = if ch_title != none and ch_title != "" { str(ch_title) } else { "CODEX" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_body, size: 8.2pt, tracking: 0.5pt, fill: p.muted)
      #render-rich(book_title, meta: meta)#h(1fr)#render-rich(right_label, meta: meta)
      #v(-2pt)#line(length: 100%, stroke: 0.8pt + p.primary)
      #v(-4pt)#line(length: 100%, stroke: 0.35pt + p.accent)
    ],
    footer: [
      #line(length: 100%, stroke: 0.45pt + p.line)
      #v(-2pt)
      #align(center)[
        #_diamond(p.accent, size: 3.5pt)#h(6pt)#text(font: p.font_body, size: 9pt, weight: "semibold", fill: p.primary)[#context counter(page).display()]#h(6pt)#_diamond(p.accent, size: 3.5pt)
      ]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.72em, spacing: 0.92em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: filete duplo e pequeno losango/ornamento geometrico em brand_accent
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true, width: 100%)[
      #_diamond(p.accent, size: 5.5pt)
      #h(6pt)
      #text(font: p.font_body, size: 15.8pt, weight: "bold", fill: p.primary)[#format-heading-title(it)]
      #v(-1pt)#line(length: 100%, stroke: 0.9pt + p.primary)
      #v(-4pt)#line(length: 100%, stroke: 0.4pt + p.accent)
    ]
  }
  // H2: refinado em cor secundaria
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #_diamond(p.secondary, size: 3.8pt)
      #h(5pt)
      #text(font: p.font_body, size: 12.4pt, weight: "semibold", fill: p.secondary)[#format-heading-title(it)]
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
  let edition = safe(meta.at("edition", default: "Edição de Colecionador"), "Edição de Colecionador")
  let blurb = meta.at("blurb", default: "")
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))
  let alpha = resolve-overlay-alpha(meta, default: 190)

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.ink, header: none, footer: none)

  // Arte monumental full-bleed com overlay ajustavel
  if cover_file != none {
    place(top + left)[#image(cover_file, width: dims.width, height: dims.height, fit: "cover")]
    if alpha > 0 {
      place(top + left)[#rect(
        width: dims.width, height: dims.height,
        fill: gradient.linear(
          overlay-color(p.ink, calc.max(0, alpha - 25)),
          overlay-color(p.ink, alpha),
          overlay-color(p.ink, calc.min(255, alpha + 40)),
          angle: 90deg,
        ),
      )]
    }
  } else {
    place(top + left)[#rect(width: dims.width, height: dims.height, fill: gradient.linear(p.primary, p.ink, angle: 160deg))]
  }

  // Moldura geometrica dupla de codice + ornamentos lineares simetricos
  std.block(width: 100%, height: 100%, inset: 11mm)[
    #std.block(width: 100%, height: 100%, stroke: 1.4pt + p.accent, inset: 3pt)[
      #std.block(width: 100%, height: 100%, stroke: 0.5pt + overlay-color(p.paper, 130), inset: (x: 13mm, y: 14mm))[
        #align(center)[
          #text(font: p.font_body, size: 8.6pt, tracking: 1.4pt, fill: p.accent)[#upper(edition)]
          #v(4mm)
          #_ornament-divider(p, width: 64mm)
        ]

        #v(16mm)
        #align(center)[
          #set par(justify: false, leading: 0.4em)
          #text(font: p.font_body, size: dims.cover_title_size + 1pt, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]
          #if subtitle != "" [
            #v(5mm)#set par(leading: 0.55em)
            #text(font: p.font_body, size: 12.2pt, style: "italic", fill: p.tint)[#render-rich(subtitle, meta: meta, dark: true)]
          ]
          #v(8mm)
          #_ornament-divider(p, width: 46mm)
          #v(7mm)
          #text(font: p.font_title, size: 11pt, weight: "semibold", tracking: 0.8pt, fill: white)[#upper(author)]
          #if date != "" [#v(2pt)#text(font: p.font_body, size: 9.2pt, fill: p.tint)[#date]]
        ]

        #v(1fr)
        #if blurb != "" [
          #std.block(width: 100%, fill: overlay-color(p.ink, 215), stroke: (top: 1pt + p.accent, bottom: 1pt + p.accent), inset: 12pt)[
            #align(center)[
              #set par(justify: false, leading: 0.62em)
              #text(font: p.font_body, size: 9.8pt, style: "italic", fill: p.tint)[#render-rich(blurb, meta: meta, dark: true)]
            ]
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
  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin, header: none,
    footer: [#align(center)[#_diamond(p.accent, size: 3.5pt)#h(6pt)#text(font: p.font_body, size: 9pt, fill: p.primary)[#context counter(page).display()]#h(6pt)#_diamond(p.accent, size: 3.5pt)]],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[#repeat(text(size: 8.5pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 3pt)[#text(font: p.font_body, size: 11pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_body, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 9.2pt, fill: p.muted)[#it]] }

  align(center)[
    #text(font: p.font_body, size: 9pt, tracking: 1.2pt, fill: p.accent)[ÍNDICE DO CÓDICE]
    #v(2pt)#text(font: p.font_body, size: 22pt, weight: "bold", fill: p.primary)[Sumário]
    #v(4pt)#_ornament-divider(p, width: 50mm)
  ]
  v(7mm)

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
  let epigraph = meta.at("epigraph", default: none)
  let epigraph_author = meta.at("epigraph_author", default: none)
  let pt_num = meta.at("part_number", default: none)
  let pt_title = meta.at("part_title", default: none)
  let pt_summary = meta.at("part_summary", default: none)
  let pt_sections = meta.at("part_sections", default: ())
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  // Frontispicio cerimonial centralizado com filetes finos, divisor geometrico e epigrafe in-universe
  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    v(22mm)
    align(center)[
      #text(font: p.font_body, size: 9.5pt, tracking: 1.5pt, fill: p.accent)[CRÔNICA · CAPÍTULO #ch_num]
      #v(4mm)
      #text(font: p.font_body, size: 34pt, weight: "bold", fill: p.primary)[#ch_num]
      #v(4mm)
      #_ornament-divider(p, width: 58mm)
      #v(6mm)
      #set par(justify: false, leading: 0.42em)
      #if register_outline [
        #show heading: it => text(font: p.font_body, size: 23pt, weight: "bold", fill: p.ink)[#it.body]
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_body, size: 23pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
      ]
      #if epigraph != none and epigraph != "" [
        #v(12mm)
        #std.block(width: 78%, fill: p.tint, stroke: (top: 0.8pt + p.accent, bottom: 0.8pt + p.accent), inset: 12pt)[
          #text(font: p.font_body, size: 10pt, style: "italic", fill: p.ink)["#render-rich(epigraph, meta: meta)"]
          #if epigraph_author != none and epigraph_author != "" [
            #v(3pt)#align(right)[#text(font: p.font_body, size: 8.6pt, fill: p.muted)[— #epigraph_author]]
          ]
        ]
      ] else if ch_summary != none and ch_summary != "" [
        #v(10mm)
        #std.block(width: 80%)[#text(font: p.font_body, size: 10.2pt, style: "italic", fill: p.muted)[#render-rich(ch_summary, meta: meta)]]
      ]
    ]
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    v(18mm)
    align(center)[
      #text(font: p.font_body, size: 9pt, tracking: 1.2pt, fill: p.accent)[PARTE #pt_num]
      #v(4mm)
      #set par(justify: false, leading: 0.44em)
      #if register_outline [
        #show heading: it => text(font: p.font_body, size: 19pt, weight: "bold", fill: p.primary)[#it.body]
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
      ] else [
        #text(font: p.font_body, size: 19pt, weight: "bold", fill: p.primary)[#render-rich(pt_title, meta: meta)]
      ]
      #v(5mm)#_ornament-divider(p, width: 42mm)
      #if pt_summary != none and pt_summary != "" [
        #v(7mm)
        #std.block(width: 82%)[#text(font: p.font_body, size: 10pt, style: "italic", fill: p.muted)[#render-rich(pt_summary, meta: meta)]]
      ]
    ]
    if meta.at("show_part_outline", default: false) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(9mm)
      std.block(width: 100%, stroke: 0.9pt + p.primary, inset: 2pt)[
        #std.block(width: 100%, stroke: 0.4pt + p.accent, inset: 11pt)[
          #text(font: p.font_body, size: 8.5pt, weight: "bold", tracking: 0.6pt, fill: p.primary)[REGISTROS DESTA PARTE]
          #v(4pt)
          #for sec in pt_sections [#grid(columns: (12pt, 1fr), gutter: 5pt, _diamond(p.accent, size: 3.5pt), std.block(inset: (bottom: 2.5pt))[#render-rich(sec, meta: meta)])]
        ]
      ]
    }
    pagebreak(weak: true)
  }
}

// Callouts no estilo Nota de Arquivo / Registro do Codice (borda dupla fina + fundo suave)
#let render-callout(block, meta) = {
  let p = palette(meta)
  let raw_k = lower(str(safe(block.at("kind", default: "nota"), "nota")))
  let cm = callout-meta(raw_k, meta)
  let codex_label = if raw_k == "nota" or raw_k == "modelo_mental" { "REGISTRO DO CÓDICE" }
    else if raw_k == "estudo_de_caso" { "NOTA DE ARQUIVO" }
    else { cm.label }
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  std.block(width: 100%, stroke: 0.9pt + cm.color, inset: 2pt, radius: 0pt, breakable: true)[
    #std.block(width: 100%, fill: cm.bg, stroke: 0.4pt + p.accent, inset: (x: 11pt, y: 9pt))[
      #std.block(sticky: true)[
        #_diamond(cm.color, size: 4pt)#h(5pt)#text(font: p.font_body, size: 8pt, weight: "bold", tracking: 0.5pt, fill: cm.color)[#codex_label]
        #if title != none and title != "" [#v(2pt)#text(font: p.font_body, size: 10.4pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
      ]
      #v(3pt)
      #set par(justify: true, leading: 0.64em)
      #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
      #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
      #if type(items) == array and items.len() > 0 [
        #v(4pt)
        #for item in items [#grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { _diamond(cm.color, size: 3.2pt) }, std.block(inset: (bottom: 2pt))[#render-rich(format-item-str(item), meta: meta)])]
      ]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "inscricao")), "inscricao")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)
  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 0pt, stroke: 0.9pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 10pt, y: 4.5pt), fill: p.code_header_bg, stroke: (bottom: 0.6pt + p.accent), sticky: true)[
      #text(font: p.font_mono, size: 7.8pt, fill: p.code_text)[#title]#h(1fr)#text(font: p.font_mono, size: 7.4pt, fill: p.accent)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 6pt, bottom: 6pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(size: 8.4pt, style: "italic", fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

// Tabuas de linhagens, hierarquias ou sistemas de poder
#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_body, size: 9.2pt, weight: "bold", fill: p.table_header_text)[#render-rich(c, meta: meta)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.55em); #text(size: 9.2pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: if y == 0 { 1.3pt + p.primary } else { 0.45pt + p.line }, bottom: if y == 0 { 1pt + p.accent } else { 0.45pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.table_header_bg } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
        inset: (x: 7pt, y: 5.5pt),
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

// Pranchas de atlas / cosmologia emolduradas por borda dupla
#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let inner = std.block(width: 100%, stroke: 1pt + p.primary, inset: 2.5pt, radius: 0pt)[
    #std.block(width: 100%, fill: p.paper, stroke: 0.45pt + p.accent, inset: 10pt)[
      #align(center)[#render-diagram-graphic(block)]
    ]
  ]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }
#let render-key-takeaways(block, meta) = {
  let m = block; m.insert("kind", "nota")
  if m.at("title", default: none) == none { m.insert("title", "Anais & Síntese") }
  render-callout(m, meta)
}

// Fragmentos de cronicas ou tratados do universo
#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, fill: p.tint, stroke: (top: 0.7pt + p.accent, bottom: 0.7pt + p.accent), inset: (x: 14pt, y: 8pt))[
    #text(font: p.font_body, style: "italic", size: 10.2pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [
      #v(3pt)#align(right)[#text(font: p.font_body, size: 8.6pt, fill: p.primary)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
    ]
  ]
}
