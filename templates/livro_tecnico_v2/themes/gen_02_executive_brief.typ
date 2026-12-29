// =========================================================================
// gen_02_executive_brief.typ — Executive Brief (Negócios, Finanças, Estratégia)
// HBR Press / The Economist Books — limpo, geométrico (2pt), síntese e números
// =========================================================================

#import "helpers.typ": *

#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let label = if ch_num != none and pt_num != none { "CAPÍTULO " + str(ch_num) + " | PARTE " + str(pt_num) } else { "EXECUTIVE BRIEF" }
  let h_off = meta.at("_heading_offset", default: 0)

  set page(
    width: dims.width, height: dims.height, fill: p.paper, margin: dims.margin,
    header: [
      #set text(font: p.font_title, size: 7.8pt, fill: p.muted)
      #text(weight: "bold", fill: p.primary)[#render-rich(book_title, meta: meta)]#h(1fr)#label
      #v(-2pt)#line(length: 100%, stroke: 0.8pt + p.primary)
    ],
    footer: [
      #line(length: 100%, stroke: 0.5pt + p.line)
      #v(-3pt)
      #set text(font: p.font_title, size: 8pt, fill: p.muted)
      #label#h(1fr)#text(weight: "bold", fill: p.primary)[#context counter(page).display()]
    ],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.66em, spacing: 0.88em)
  set heading(numbering: meta.at("heading_numbering", default: none))

  // H1: barra superior curta na cor de acento + tipografia sans bold forte
  show heading.where(level: 1 + h_off): it => {
    v(7mm, weak: true)
    std.block(sticky: true)[
      #rect(width: 22mm, height: 2.5pt, fill: p.accent)
      #v(3pt)
      #text(font: p.font_heading, size: 16pt, weight: "bold", fill: p.primary)[#format-heading-title(it)]
    ]
  }
  // H2: cor secundaria limpa
  show heading.where(level: 2 + h_off): it => {
    v(5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 12.4pt, weight: "bold", fill: p.secondary)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: 3 + h_off): it => {
    v(3.5mm, weak: true)
    std.block(sticky: true)[
      #text(font: p.font_heading, size: 10.8pt, weight: "semibold", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [#set text(font: p.font_title, size: 8.4pt, fill: p.muted); #it]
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
  let top_h = dims.height * 0.44

  set page(width: dims.width, height: dims.height, margin: 0mm, fill: p.primary, header: none, footer: none)

  // Metade superior: arte conceitual limpa
  if cover_file != none {
    place(top + left)[#image(cover_file, width: dims.width, height: top_h, fit: "cover")]
    if alpha > 0 {
      place(top + left)[#rect(width: dims.width, height: top_h, fill: overlay-color(p.ink, calc.min(alpha, 95)))]
    }
  } else {
    place(top + left)[#rect(width: dims.width, height: top_h, fill: p.tint)]
  }

  // Faixa horizontal fina na cor de acento separando as duas metades
  place(top + left, dy: top_h)[#rect(width: dims.width, height: 3.5mm, fill: p.accent)]

  // Metade inferior estruturada em brand_primary
  place(top + left, dy: top_h + 3.5mm)[
    #std.block(width: dims.width, height: dims.height - top_h - 3.5mm, fill: p.primary, inset: (x: dims.cover_margin_x, top: 12mm, bottom: 14mm))[
      #text(font: p.font_title, size: 8.2pt, weight: "bold", tracking: 0.7pt, fill: p.accent)[#upper(edition)#if level != none and level != "" [ · #upper(str(level))]]
      #v(5mm)
      #set par(justify: false, leading: 0.35em)
      #text(font: p.font_title, size: dims.cover_title_size - 1pt, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]
      #if subtitle != "" [
        #v(4mm)#set par(leading: 0.52em)
        #text(font: p.font_body, size: 11.8pt, fill: p.tint)[#render-rich(subtitle, meta: meta, dark: true)]
      ]
      #v(6mm)
      #text(font: p.font_title, size: 10.5pt, weight: "semibold", fill: white)[#author]#if date != "" [#h(8pt)#text(size: 9.5pt, fill: p.tint)[| #date]]
      #v(1fr)
      #if blurb != "" or (type(bullets) == array and bullets.len() > 0) [
        #std.block(width: 100%, fill: overlay-color(p.ink, 175), stroke: (left: 3pt + p.accent), inset: 11pt, radius: 2pt)[
          #if blurb != "" [#text(font: p.font_body, size: 9.4pt, fill: p.tint)[#render-rich(blurb, meta: meta, dark: true)]]
          #if type(bullets) == array and bullets.len() > 0 [
            #v(4pt)
            #for item in bullets [#grid(columns: (10pt, 1fr), gutter: 4pt, accent-bullet(p.accent, size: 3.8pt), std.block(inset: (bottom: 2pt))[#text(font: p.font_title, size: 9.1pt, fill: white)[#render-rich(item, meta: meta, dark: true)]])]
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
    footer: [#line(length: 100%, stroke: 0.5pt + p.line)#v(-3pt)#set text(font: p.font_title, size: 8pt, fill: p.muted); #render-rich(book_title, meta: meta)#h(1fr)#text(weight: "bold", fill: p.primary)[#context counter(page).display()]],
  )
  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[#repeat(text(size: 8pt, fill: p.line)[.])])
  show outline.entry.where(level: 1): it => { v(9pt, weak: true); std.block(below: 2.5pt)[#text(font: p.font_heading, size: 10.8pt, weight: "bold", fill: p.primary)[#it]] }
  show outline.entry.where(level: 2): it => { v(3pt, weak: true); std.block(below: 1.5pt)[#text(font: p.font_heading, size: 9.6pt, weight: "semibold", fill: p.ink)[#it]] }
  show outline.entry.where(level: 3): it => { std.block(below: 1pt)[#text(font: p.font_body, size: 9pt, fill: p.muted)[#it]] }

  rect(width: 24mm, height: 3pt, fill: p.accent); v(3pt)
  text(font: p.font_heading, size: 22pt, weight: "bold", fill: p.primary)[Sumário Executivo]
  v(3pt); line(length: 100%, stroke: 1pt + p.primary); v(6mm)

  if type(content) != array or content.len() == 0 {
    outline(title: none, depth: 3, indent: 1.4em)
  } else {
    for blk in content {
      let t = lower(str(blk.at("type", default: "")))
      if t == "heading" { v(4pt, weak: true); text(font: p.font_heading, size: 11.5pt, weight: "bold", fill: p.primary)[#render-rich(blk.at("text", default: ""), meta: meta)]; v(2pt) }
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
  let pt_sections = meta.at("part_sections", default: ())
  let reading_time = meta.at("reading_time", default: none)
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  if show_ch and ch_num != none and ch_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    let ch_str = if type(ch_num) == int and ch_num < 10 { "0" + str(ch_num) } else { str(ch_num) }
    rect(width: 100%, height: 4pt, fill: p.primary)
    v(6mm)
    grid(
      columns: (28mm, 1fr),
      gutter: 8mm,
      std.block(width: 100%)[
        #text(font: p.font_title, size: 8pt, weight: "bold", fill: p.accent)[CAPÍTULO]
        #v(-2pt)
        #text(font: p.font_title, size: 38pt, weight: "bold", fill: p.primary)[#ch_str]
      ],
      std.block(width: 100%, inset: (top: 4pt))[
        #set par(justify: false, leading: 0.4em)
        #if register_outline [
          #show heading: it => text(font: p.font_heading, size: 22pt, weight: "bold", fill: p.ink)[#it.body]
          #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
        ] else [
          #text(font: p.font_heading, size: 22pt, weight: "bold", fill: p.ink)[#render-rich(ch_title, meta: meta)]
        ]
      ],
    )
    v(5mm); line(length: 100%, stroke: 0.8pt + p.line)
    if ch_summary != none and ch_summary != "" {
      v(6mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 3pt + p.primary), inset: 12pt, radius: 2pt)[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.primary)[RESUMO EXECUTIVO]
        #v(3pt)#render-rich(ch_summary, meta: meta)
      ]
    }
    if type(ch_objs) == array and ch_objs.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 12pt, radius: 2pt)[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.secondary)[OBJETIVOS-CHAVE]
        #v(4pt)
        #for obj in ch_objs [#grid(columns: (10pt, 1fr), gutter: 5pt, accent-bullet(p.accent, size: 4pt), std.block(inset: (bottom: 2.5pt))[#render-rich(obj, meta: meta)])]
      ]
    }
    if type(ch_parts) == array and ch_parts.len() > 0 {
      v(6mm)
      std.block(width: 100%, fill: p.tint, inset: 12pt, radius: 2pt)[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.ink)[AGENDA DO CAPÍTULO]
        #v(4pt)
        #for cp in ch_parts [#grid(columns: (42pt, 1fr), gutter: 6pt, text(font: p.font_title, size: 8.4pt, weight: "bold", fill: p.primary)[Parte #cp.at("part_number", default: "")], std.block(inset: (bottom: 2.5pt))[#render-rich(cp.at("part_title", default: ""), meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }

  if pt_num != none and pt_title != none {
    set page(width: dims.width, height: dims.height, margin: dims.margin, fill: p.paper, header: none, footer: none)
    rect(width: 100%, height: 3pt, fill: p.primary)
    v(5mm)
    grid(
      columns: (auto, 1fr),
      align: (left + horizon, right + horizon),
      text(font: p.font_title, size: 8.4pt, weight: "bold", fill: p.accent)[PARTE #pt_num],
      if reading_time != none and reading_time != "" [
        #text(font: p.font_title, size: 8.2pt, fill: p.muted)[Leitura: #reading_time]
      ],
    )
    v(3mm)
    set par(justify: false, leading: 0.42em)
    if register_outline {
      show heading: it => text(font: p.font_heading, size: 19pt, weight: "bold", fill: p.primary)[#it.body]
      heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
    } else {
      text(font: p.font_heading, size: 19pt, weight: "bold", fill: p.primary)[#render-rich(pt_title, meta: meta)]
    }
    if pt_summary != none and pt_summary != "" {
      v(6mm)
      std.block(width: 100%, fill: p.tint, stroke: (left: 3pt + p.accent), inset: 11pt, radius: 2pt)[
        #text(font: p.font_title, size: 8pt, weight: "bold", fill: p.primary)[RESUMO EXECUTIVO]
        #v(3pt)#set par(justify: true); #render-rich(pt_summary, meta: meta)
      ]
    }
    if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 {
      v(6mm)
      std.block(width: 100%, stroke: 0.7pt + p.line, inset: 11pt, radius: 2pt)[
        #text(font: p.font_title, size: 8.2pt, weight: "bold", fill: p.primary)[PONTOS DE ANÁLISE]
        #v(4pt)
        #for (i, sec) in pt_sections.enumerate() [#grid(columns: (18pt, 1fr), gutter: 5pt, text(font: p.font_title, size: 8.5pt, weight: "bold", fill: p.accent)[#(i + 1).], std.block(inset: (bottom: 2.5pt))[#render-rich(sec, meta: meta)])]
      ]
    }
    pagebreak(weak: true)
  }
}

#let render-callout(block, meta) = {
  let p = palette(meta)
  let raw_k = lower(str(safe(block.at("kind", default: "nota"), "nota")))
  let cm = callout-meta(raw_k, meta)
  let exec_label = if raw_k == "modelo_mental" or raw_k == "boa_pratica" or raw_k == "dica" { "INSIGHT ESTRATÉGICO" }
    else if raw_k == "estudo_de_caso" { "CASO DE MERCADO" }
    else if raw_k == "problema" or raw_k == "erro_comum" or raw_k == "atencao" { "RISCO & ALERTA" }
    else { cm.label }
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  std.block(width: 100%, fill: cm.bg, stroke: (left: 3.5pt + cm.color, rest: 0.5pt + p.line), inset: (x: 12pt, y: 9pt), radius: 2pt, breakable: true)[
    #std.block(sticky: true)[
      #text(font: p.font_title, size: 7.8pt, weight: "bold", fill: cm.color)[#exec_label]
      #if title != none and title != "" [#v(2pt)#text(font: p.font_heading, size: 10.4pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]]
    ]
    #v(3pt)
    #set par(justify: false, leading: 0.62em)
    #if body_text != none and body_text != "" [#render-rich(body_text, meta: meta)]
    #if type(paragraphs) == array { for para in paragraphs { v(3pt); render-rich(para, meta: meta) } }
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [#grid(columns: (13pt, 1fr), gutter: 5pt, if cm.is_checklist { checkbox-icon(cm.color) } else { accent-bullet(cm.color, size: 3.8pt) }, std.block(inset: (bottom: 2pt))[#render-rich(format-item-str(item), meta: meta)])]
    ]
  ]
}

#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "modelo")), "modelo")
  let caption = block.at("caption", default: none)
  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(width: 100%, inset: 0pt, radius: 2pt, stroke: 0.7pt + p.code_border, fill: p.code_bg, clip: true, breakable: line-count > 22)[
    #std.block(width: 100%, inset: (x: 10pt, y: 4.5pt), fill: p.code_header_bg, sticky: true)[
      #text(font: p.font_mono, size: 7.8pt, weight: "semibold", fill: p.code_text)[#title]#h(1fr)#text(font: p.font_mono, size: 7.4pt, weight: "bold", fill: p.code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 6pt, bottom: 6pt))[#render-code-lines(block, meta, code-size: dims.code_size)]
  ]
  if caption != none and caption != "" { v(2pt); align(center)[#text(font: p.font_title, size: 8.2pt, fill: p.muted)[#render-rich(caption, meta: meta)]] }
}

// Tabelas financeiras/comparativas de precisao (cabecalho solido, zebra suave)
#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)
  if type(columns) != array or columns.len() == 0 {
    std.block(inset: 8pt, stroke: 0.6pt + p.line)[#text(fill: p.muted)[Tabela omitida: columns ausentes.]]
  } else {
    let header_cells = columns.map(c => [#set par(justify: false); #text(font: p.font_heading, size: 9pt, weight: "bold", fill: white)[#render-rich(c, meta: meta, dark: true)]])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row { body_cells.push([#set par(justify: false, leading: 0.52em); #text(size: 9pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]]) }
      }
    }
    figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: table)[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (top: none, bottom: if y == 0 { 1.5pt + p.accent } else { 0.45pt + p.line }, left: none, right: none),
        fill: (x, y) => if y == 0 { p.primary } else if calc.rem(y, 2) == 0 { p.tint } else { p.table_body_bg },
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
  let inner = std.block(width: 100%, fill: p.paper, stroke: (top: 1.5pt + p.primary, rest: 0.6pt + p.line), inset: 10pt, radius: 2pt)[#align(center)[#render-diagram-graphic(block)]]
  figure(caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] }, kind: image, inner)
}

#let render-checklist(block, meta) = { let m = block; m.insert("kind", "checklist"); render-callout(m, meta) }

// Key takeaways como "Plano de Acao"
#let render-key-takeaways(block, meta) = {
  let p = palette(meta)
  let title = safe(block.at("title", default: "Plano de Ação"), "Plano de Ação")
  let body_text = block.at("text", default: none)
  let items = block.at("items", default: ())
  std.block(width: 100%, fill: p.tint, stroke: (top: 3pt + p.primary, rest: 0.6pt + p.line), inset: 12pt, radius: 2pt, breakable: true)[
    #text(font: p.font_title, size: 8pt, weight: "bold", fill: p.accent)[PLANO DE AÇÃO]
    #v(2pt)#text(font: p.font_heading, size: 10.6pt, weight: "bold", fill: p.primary)[#render-rich(title, meta: meta)]
    #if body_text != none and body_text != "" [#v(3pt)#render-rich(body_text, meta: meta)]
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for (i, item) in items.enumerate() [#grid(columns: (18pt, 1fr), gutter: 5pt, text(font: p.font_title, size: 8.6pt, weight: "bold", fill: p.primary)[#(i + 1).], std.block(inset: (bottom: 2.5pt))[#render-rich(format-item-str(item), meta: meta)])]
    ]
  ]
}

#let render-quote(block, meta) = {
  let p = palette(meta)
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)
  std.block(width: 100%, inset: (left: 12pt, y: 6pt), stroke: (left: 3pt + p.accent))[
    #text(font: p.font_body, style: "italic", size: 10.4pt, fill: p.ink)["#render-rich(block.at("text", default: ""), meta: meta)"]
    #if author != none or source != none [#v(2pt)#text(font: p.font_title, size: 8.6pt, weight: "bold", fill: p.primary)[— #safe(author, "")#if author != none and source != none [, ]#safe(source, "")]]
  ]
}
