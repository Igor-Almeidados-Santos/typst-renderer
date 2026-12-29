// =========================================================================
// theme.typ — Tema editorial padrão de livro_tecnico_v2
// Implementa integralmente o contrato das 11 funções obrigatórias.
// =========================================================================

#import "helpers.typ": *

// 1. apply-page-setup(meta, options, body)
#let apply-page-setup(meta, options, body) = {
  let p = palette(meta)
  let dims = paper-dims(options)
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let ch_num = meta.at("chapter_number", default: none)
  let pt_num = meta.at("part_number", default: none)
  let explicit_label = meta.at("running_header", default: none)
  let chapter_label = if explicit_label != none {
    str(explicit_label)
  } else if ch_num != none and pt_num != none {
    "Capítulo " + str(ch_num) + " — Parte " + str(pt_num)
  } else {
    ""
  }
  let heading_numbering = meta.at("heading_numbering", default: none)
  let h_off = meta.at("_heading_offset", default: 0)
  let h1_lvl = 1 + h_off
  let h2_lvl = 2 + h_off
  let h3_lvl = 3 + h_off

  set page(
    width: dims.width,
    height: dims.height,
    fill: p.paper,
    margin: dims.margin,
    header: [
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #render-rich(book_title, meta: meta)
      #h(1fr)
      #text(weight: "medium")[#chapter_label]
      #v(-2pt)
      #line(length: 100%, stroke: (paint: p.line, thickness: 0.6pt))
    ],
    footer: [
      #line(length: 100%, stroke: (paint: p.line, thickness: 0.4pt))
      #v(-3pt)
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #chapter_label
      #h(1fr)
      #text(weight: "semibold", fill: p.heading)[#context counter(page).display()]
    ],
  )

  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br", hyphenate: true)
  set par(justify: true, leading: 0.68em, spacing: 0.9em)
  set heading(numbering: heading_numbering)
  show heading.where(level: h1_lvl): it => {
    v(7mm, weak: true)
    block(sticky: true)[
      #text(font: p.font_heading, size: 16.5pt, weight: "bold", fill: p.heading)[#format-heading-title(it)]
      #v(-2pt)
      #line(length: 28mm, stroke: (paint: p.heading_rule, thickness: 1.8pt))
    ]
  }
  show heading.where(level: h2_lvl): it => {
    v(5mm, weak: true)
    block(sticky: true)[
      #text(font: p.font_heading, size: 13.2pt, weight: "bold", fill: p.heading)[#format-heading-title(it)]
    ]
  }
  show heading.where(level: h3_lvl): it => {
    v(3.5mm, weak: true)
    block(sticky: true)[
      #text(font: p.font_heading, size: 11pt, weight: "bold", fill: p.heading_muted)[#format-heading-title(it)]
    ]
  }
  show raw.where(block: true): set text(font: p.font_mono, size: dims.code_size, fill: p.ink, hyphenate: false)
  show figure.caption: it => [
    #set text(font: p.font_title, size: 8.8pt, fill: p.muted, style: "italic")
    #it
  ]
  body
}

// 2. render-cover(meta)
#let render-cover(meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")
  let title = safe(meta.at("title", default: book_title), book_title)
  let subtitle = safe(meta.at("subtitle", default: ""), "")
  let author = safe(meta.at("author", default: "Autor"), "Autor")
  let date = safe(meta.at("date", default: ""), "")
  let edition = safe(meta.at("edition", default: "Edição 1"), "Edição 1")
  let level_label = meta.at("level", default: none)
  let blurb = meta.at(
    "blurb",
    default: "Um livro técnico com profundidade, foco em aplicação e padrão editorial profissional.",
  )
  let bullets = meta.at("bullets", default: ())
  let cover_file = meta.at("cover_image_file", default: meta.at("cover_image_path", default: none))

  let raw_alpha = meta.at("cover_overlay_alpha", default: 185)
  let overlay_alpha = if type(raw_alpha) == int or type(raw_alpha) == float {
    calc.max(0, calc.min(255, int(raw_alpha)))
  } else {
    185
  }

  set page(
    width: dims.width,
    height: dims.height,
    margin: (top: 0mm, bottom: 0mm, left: 0mm, right: 0mm),
    header: none,
    footer: none,
  )

  if cover_file != none {
    place(top + left)[#image(cover_file, width: dims.width, height: dims.height, fit: "cover")]
    if overlay_alpha > 0 {
      let top_alpha = calc.max(0, overlay_alpha - 25)
      let bot_alpha = calc.min(255, overlay_alpha + 35)
      place(top + left)[#rect(
        width: dims.width,
        height: dims.height,
        fill: gradient.linear(
          rgb(9, 14, 26, top_alpha),
          rgb(9, 14, 26, overlay_alpha),
          rgb(9, 14, 26, bot_alpha),
          angle: 90deg,
        ),
      )]
    }
  } else {
    place(top + left)[#rect(
      width: dims.width,
      height: dims.height,
      fill: gradient.linear(p.primary, p.ink, angle: 135deg),
    )]
    place(top + right)[#rect(width: dims.width * 0.30, height: dims.height, fill: rgb(255, 255, 255, 10))]
  }

  place(top + left)[#rect(width: dims.width, height: 6mm, fill: p.accent)]

  block(
    width: 100%,
    height: 100%,
    inset: (left: dims.cover_margin_x, right: dims.cover_margin_x, top: 24mm, bottom: 18mm),
  )[
    #set text(font: p.font_title, fill: white)

    #box(
      fill: p.accent,
      inset: (x: 8pt, y: 4pt),
      radius: 3pt,
    )[#text(size: 8.5pt, weight: "bold", fill: p.ink)[#upper(edition)]]#if level_label != none and level_label != "" [#h(6pt)#box(
      fill: rgb(255, 255, 255, 28),
      stroke: (paint: rgb(255, 255, 255, 80), thickness: 0.7pt),
      inset: (x: 8pt, y: 4pt),
      radius: 3pt,
    )[#text(size: 8.5pt, weight: "semibold", fill: white)[#upper(str(level_label))]]]

    #v(14mm)
    #set par(justify: false, leading: 0.35em)
    #text(size: dims.cover_title_size, weight: "bold", fill: white)[#render-rich(title, meta: meta, dark: true)]

    #if subtitle != "" [
      #v(5mm)
      #set par(leading: 0.55em)
      #text(size: 13pt, weight: "regular", fill: rgb(226, 232, 240))[#render-rich(subtitle, meta: meta, dark: true)]
    ]

    #v(8mm)
    #line(length: 48mm, stroke: (paint: p.accent, thickness: 2.5pt))

    #v(8mm)
    #text(size: 11pt, weight: "semibold", fill: white)[#author]
    #if date != "" [
      #h(10pt)
      #text(size: 10pt, fill: rgb(148, 163, 184))[|  #date]
    ]

    #v(1fr)

    #block(
      width: 100%,
      fill: rgb(11, 18, 32, 220),
      stroke: (left: (paint: p.accent, thickness: 3.5pt), rest: (paint: rgb(255, 255, 255, 38), thickness: 0.6pt)),
      inset: (x: 16pt, y: 14pt),
      radius: 4pt,
    )[
      #text(size: 9pt, weight: "bold", tracking: 0.4pt, fill: p.accent)[SOBRE ESTE LIVRO]
      #v(4pt)
      #set par(justify: false, leading: 0.6em)
      #text(font: p.font_body, size: 10pt, fill: rgb(226, 232, 240))[#render-rich(blurb, meta: meta, dark: true)]
      #if type(bullets) == array and bullets.len() > 0 [
        #v(6pt)
        #for item in bullets [
          #grid(
            columns: (10pt, 1fr),
            gutter: 4pt,
            align: (left + top, left + top),
            accent-bullet(p.accent, size: 4pt),
            block(inset: (bottom: 2.5pt))[
              #text(font: p.font_title, size: 9.5pt, fill: rgb(241, 245, 249))[#render-rich(item, meta: meta, dark: true)]
            ],
          )
        ]
      ]
    ]
  ]
  pagebreak(weak: true)
}

// 3. render-toc(meta, content)
#let render-toc(meta, content) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let book_title = safe(meta.at("book_title", default: meta.at("title", default: "Sem título")), "Sem título")

  set page(
    width: dims.width,
    height: dims.height,
    fill: p.paper,
    margin: dims.margin,
    header: none,
    footer: [
      #line(length: 100%, stroke: (paint: p.line, thickness: 0.4pt))
      #v(-3pt)
      #set text(font: p.font_title, size: 8.5pt, fill: p.muted)
      #render-rich(book_title, meta: meta)
      #h(1fr)
      #text(weight: "semibold", fill: p.heading)[#context counter(page).display()]
    ],
  )

  set text(font: p.font_body, size: dims.body_size, fill: p.body, lang: "pt", region: "br")
  set par(justify: false, leading: 0.58em)

  set outline.entry(fill: box(width: 1fr, inset: (x: 5pt))[
    #repeat(text(font: p.font_body, size: 8.5pt, fill: p.line)[.])
  ])
  show outline.entry.where(level: 1): it => {
    v(10pt, weak: true)
    block(below: 3pt)[
      #text(font: p.font_heading, size: 11pt, weight: "bold", fill: p.heading)[#it]
    ]
  }
  show outline.entry.where(level: 2): it => {
    v(4pt, weak: true)
    block(below: 2pt)[
      #text(font: p.font_heading, size: 9.8pt, weight: "semibold", fill: p.ink)[#it]
    ]
  }
  show outline.entry.where(level: 3): it => {
    block(below: 1.5pt)[
      #text(font: p.font_body, size: 9.2pt, weight: "regular", fill: p.muted)[#it]
    ]
  }

  text(font: p.font_title, size: 8.5pt, weight: "bold", tracking: 0.4pt, fill: p.accent)[MAPA DO LIVRO]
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
      if t == "heading" {
        let lvl = blk.at("level", default: 1)
        let sz = if lvl <= 1 { 13pt } else { 10.5pt }
        v(4pt, weak: true)
        text(font: p.font_heading, size: sz, weight: "bold", fill: p.heading)[
          #render-rich(blk.at("text", default: ""), meta: meta)
        ]
        v(2pt)
      } else if t == "paragraph" {
        par[#render-rich(blk.at("text", default: ""), meta: meta)]
      } else if t == "list" {
        for item in blk.at("items", default: ()) {
          block(inset: (left: 3mm, top: 1.4mm, bottom: 1.4mm))[
            #text(font: p.font_body, size: 10.2pt, fill: p.body)[#render-rich(item, meta: meta)]
          ]
        }
      } else if t == "table" {
        let cap = blk.at("caption", default: none)
        if cap != none {
          text(font: p.font_heading, size: 10.5pt, weight: "bold", fill: p.heading_muted)[#render-rich(cap, meta: meta)]
          v(1.5mm)
        }
        for row in blk.at("rows", default: ()) {
          let line_str = if type(row) == array { row.join(" — ") } else { str(row) }
          block(inset: (left: 3mm, top: 1.2mm, bottom: 1.2mm))[
            #text(font: p.font_body, size: 10pt, fill: p.body)[#render-rich(line_str, meta: meta)]
          ]
        }
      }
      v(2mm)
    }
  }
  pagebreak(weak: true)
}

// 4. render-part-opening(meta, content)
#let render-part-opening(meta, content) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let ch_num = meta.at("chapter_number", default: none)
  let ch_title = meta.at("chapter_title", default: none)
  let ch_summary = meta.at("chapter_summary", default: none)
  let ch_objs = meta.at("learning_objectives", default: none)
  let ch_parts = meta.at("chapter_parts", default: none)
  let pt_num = meta.at("part_number", default: none)
  let pt_title = meta.at("part_title", default: none)
  let pt_summary = meta.at("part_summary", default: none)
  let pt_prereqs = meta.at("prerequisites", default: none)
  let pt_objs = meta.at("part_objectives", default: none)
  let pt_sections = meta.at("part_sections", default: none)
  let reading_time = meta.at("reading_time", default: none)
  let register_outline = meta.at("_register_outline", default: false)
  let show_ch_cover = meta.at("show_chapter_cover", default: (ch_num != none and ch_title != none and pt_num == 1))

  // Abertura de capitulo (quando aplicavel)
  if show_ch_cover and ch_num != none and ch_title != none {
    set page(
      width: dims.width,
      height: dims.height,
      margin: (top: 0mm, bottom: 0mm, left: 0mm, right: 0mm),
      fill: p.tint,
      header: none,
      footer: none,
    )
    let ch_num_str = if type(ch_num) == int and ch_num < 10 { "0" + str(ch_num) } else { str(ch_num) }

    block(width: dims.width, height: 54mm, fill: p.primary, inset: (x: dims.cover_margin_x, y: 13mm))[
      #align(bottom + left)[
        #text(font: p.font_title, size: 10pt, weight: "bold", tracking: 0.4pt, fill: p.accent)[CAPÍTULO #ch_num_str]
        #v(2pt)
        #text(font: p.font_title, size: 44pt, weight: "bold", fill: rgb(255, 255, 255, 238))[#ch_num_str]
      ]
    ]

    pad(x: dims.cover_margin_x, top: 16mm, bottom: 18mm)[
      #set par(justify: false, leading: 0.45em)
      #if register_outline [
        #show heading: it => {
          text(font: p.font_heading, size: 24pt, weight: "bold", fill: p.heading)[#it.body]
        }
        #heading(level: 1, numbering: none)[Capítulo #ch_num — #render-rich(ch_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 24pt, weight: "bold", fill: p.heading)[#render-rich(ch_title, meta: meta)]
      ]

      #v(5mm)
      #line(length: 56mm, stroke: (paint: p.heading_rule, thickness: 2.5pt))

      #if ch_summary != none and ch_summary != "" [
        #v(7mm)
        #set par(justify: true, leading: 0.68em)
        #text(font: p.font_body, size: 11pt, fill: p.body)[#render-rich(ch_summary, meta: meta)]
      ]

      #if type(ch_objs) == array and ch_objs.len() > 0 [
        #v(8mm)
        #block(
          width: 100%,
          fill: p.paper,
          stroke: (left: (paint: p.secondary, thickness: 3pt), rest: (paint: p.line, thickness: 0.6pt)),
          inset: 14pt,
          radius: 4pt,
        )[
          #text(font: p.font_title, size: 9pt, weight: "bold", tracking: 0.4pt, fill: p.secondary)[OBJETIVOS DESTE CAPÍTULO]
          #v(6pt)
          #for obj in ch_objs [
            #grid(
              columns: (10pt, 1fr),
              gutter: 5pt,
              align: (left + top, left + top),
              check-dot(p.secondary),
              block(inset: (bottom: 3pt))[
                #text(font: p.font_body, size: 10pt, fill: p.body)[#render-rich(obj, meta: meta)]
              ],
            )
          ]
        ]
      ]

      #if type(ch_parts) == array and ch_parts.len() > 0 [
        #v(8mm)
        #block(
          width: 100%,
          fill: p.paper,
          stroke: (left: (paint: p.primary, thickness: 3pt), rest: (paint: p.line, thickness: 0.6pt)),
          inset: 14pt,
          radius: 4pt,
        )[
          #text(font: p.font_title, size: 9pt, weight: "bold", tracking: 0.4pt, fill: p.primary)[ROTEIRO DO CAPÍTULO]
          #v(6pt)
          #for cp in ch_parts [
            #let pnum = cp.at("part_number", default: "")
            #let ptitle = cp.at("part_title", default: "")
            #let prt = cp.at("reading_time", default: "")
            #grid(
              columns: (48pt, 1fr),
              gutter: 6pt,
              align: (left + top, left + top),
              box(fill: p.tint, inset: (x: 5pt, y: 2pt), radius: 2.5pt)[
                #text(font: p.font_title, size: 8pt, weight: "bold", fill: p.primary)[PARTE #pnum]
              ],
              block(inset: (bottom: 4pt))[
                #text(font: p.font_heading, size: 9.8pt, weight: "medium", fill: p.ink)[#render-rich(ptitle, meta: meta)]
                #if prt != "" [
                  #h(6pt)
                  #text(font: p.font_title, size: 8.2pt, fill: p.muted)[(#prt)]
                ]
              ],
            )
          ]
        ]
      ]
    ]
    place(bottom + left)[#rect(width: dims.width, height: 5mm, fill: p.heading_rule)]
    pagebreak(weak: true)
  }

  // Abertura de parte + card "Nesta parte"
  if pt_num != none and pt_title != none {
    let ch_prefix = if ch_num != none {
      "Capítulo " + str(ch_num) + (if ch_title != none { " — " + str(ch_title) } else { "" })
    } else {
      ""
    }
    set page(
      width: dims.width,
      height: dims.height,
      margin: (top: 0mm, bottom: 0mm, left: 0mm, right: 0mm),
      fill: p.paper,
      header: none,
      footer: none,
    )
    rect(width: dims.width, height: 14mm, fill: p.tint)
    pad(x: dims.cover_margin_x, top: 20mm, bottom: 18mm)[
      #if ch_prefix != "" [
        #text(font: p.font_title, size: 9.2pt, weight: "semibold", tracking: 0.4pt, fill: p.muted)[#render-rich(ch_prefix, meta: meta)]
        #v(6pt)
      ]

      #box(
        fill: p.primary,
        inset: (x: 8pt, y: 3.5pt),
        radius: 3pt,
      )[#text(font: p.font_title, size: 8.5pt, weight: "bold", fill: white)[PARTE #pt_num]]#if reading_time != none and reading_time != "" [#h(6pt)#box(
        fill: p.tint,
        stroke: (paint: p.line, thickness: 0.6pt),
        inset: (x: 8pt, y: 3.5pt),
        radius: 3pt,
      )[#text(font: p.font_title, size: 8.5pt, weight: "medium", fill: p.muted)[Leitura: #reading_time]]]

      #v(7mm)
      #set par(justify: false, leading: 0.45em)
      #if register_outline [
        #show heading: it => {
          text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.heading)[#it.body]
        }
        #heading(level: 2, numbering: none)[Parte #pt_num — #render-rich(pt_title, meta: meta)]
      ] else [
        #text(font: p.font_heading, size: 20pt, weight: "bold", fill: p.heading)[#render-rich(pt_title, meta: meta)]
      ]

      #v(5mm)
      #line(length: 48mm, stroke: (paint: p.heading_rule, thickness: 2pt))

      #if pt_summary != none and pt_summary != "" [
        #v(7mm)
        #set par(justify: true, leading: 0.68em)
        #text(font: p.font_body, size: 10.8pt, fill: p.body)[#render-rich(pt_summary, meta: meta)]
      ]

      #if pt_prereqs != none and pt_prereqs != "" [
        #v(6mm)
        #block(
          width: 100%,
          fill: p.tint,
          stroke: (left: (paint: p.muted, thickness: 2.5pt), rest: (paint: p.line, thickness: 0.5pt)),
          inset: (x: 12pt, y: 9pt),
          radius: 3.5pt,
        )[
          #text(font: p.font_title, size: 8.2pt, weight: "bold", tracking: 0.4pt, fill: p.muted)[PRÉ-REQUISITOS]
          #v(3pt)
          #text(font: p.font_body, size: 9.8pt, fill: p.body)[#render-rich(pt_prereqs, meta: meta)]
        ]
      ]

      #if type(pt_objs) == array and pt_objs.len() > 0 [
        #v(7mm)
        #block(
          width: 100%,
          fill: rgb(0xEC, 0xFD, 0xF5),
          stroke: (left: (paint: p.secondary, thickness: 3pt), rest: (paint: p.line, thickness: 0.5pt)),
          inset: 12pt,
          radius: 4pt,
        )[
          #text(font: p.font_title, size: 8.5pt, weight: "bold", tracking: 0.4pt, fill: p.secondary)[OBJETIVOS DE APRENDIZAGEM]
          #v(5pt)
          #for obj in pt_objs [
            #grid(
              columns: (10pt, 1fr),
              gutter: 5pt,
              align: (left + top, left + top),
              check-dot(p.secondary),
              block(inset: (bottom: 2.5pt))[
                #text(font: p.font_body, size: 9.8pt, fill: p.body)[#render-rich(obj, meta: meta)]
              ],
            )
          ]
        ]
      ]

      #if meta.at("show_part_outline", default: true) and type(pt_sections) == array and pt_sections.len() > 0 [
        #v(8mm)
        #block(
          width: 100%,
          fill: p.tint,
          stroke: (left: (paint: p.accent, thickness: 3pt), rest: (paint: p.line, thickness: 0.6pt)),
          inset: 14pt,
          radius: 4pt,
        )[
          #text(font: p.font_title, size: 8.8pt, weight: "bold", tracking: 0.4pt, fill: p.primary)[NESTA PARTE]
          #v(6pt)
          #set par(justify: false, leading: 0.55em)
          #for (idx, sec) in pt_sections.enumerate() [
            #grid(
              columns: (18pt, 1fr),
              gutter: 5pt,
              align: (right + top, left + top),
              text(font: p.font_mono, size: 8.5pt, weight: "bold", fill: p.accent)[#(if idx + 1 < 10 { "0" + str(idx + 1) } else { str(idx + 1) })],
              block(inset: (bottom: 3.5pt))[
                #text(font: p.font_heading, size: 9.8pt, weight: "medium", fill: p.ink)[#render-rich(sec, meta: meta)]
              ],
            )
          ]
        ]
      ]
    ]
    pagebreak(weak: true)
  }
}

// 5. render-callout(block, meta)
#let render-callout(block, meta) = {
  let p = palette(meta)
  let cm = callout-meta(block.at("kind", default: "nota"), meta)
  let title = block.at("title", default: none)
  let body_text = block.at("text", default: none)
  let paragraphs = block.at("paragraphs", default: ())
  let items = block.at("items", default: ())

  std.block(
    width: 100%,
    fill: cm.bg,
    stroke: (
      left: (paint: cm.color, thickness: 3.5pt),
      top: (paint: p.line, thickness: 0.4pt),
      right: (paint: p.line, thickness: 0.4pt),
      bottom: (paint: p.line, thickness: 0.4pt),
    ),
    inset: (x: 12pt, y: 10pt),
    radius: (right: 4pt, left: 1.5pt),
    breakable: true,
  )[
    #std.block(sticky: true)[
      #text(font: p.font_title, size: 8pt, weight: "bold", tracking: 0.35pt, fill: cm.color)[#cm.label]
      #if title != none and title != "" [
        #v(2pt)
        #text(font: p.font_heading, size: 10.5pt, weight: "bold", fill: p.ink)[#render-rich(title, meta: meta)]
      ]
    ]
    #v(4pt)
    #set par(justify: false, leading: 0.62em)
    #if body_text != none and body_text != "" [
      #render-rich(body_text, meta: meta)
    ]
    #if type(paragraphs) == array and paragraphs.len() > 0 [
      #for para in paragraphs [
        #v(3pt)
        #render-rich(para, meta: meta)
      ]
    ]
    #if type(items) == array and items.len() > 0 [
      #v(4pt)
      #for item in items [
        #let item_str = if type(item) == dictionary {
          let t = safe(item.at("title", default: ""), "")
          let d = safe(item.at("text", default: item.at("body", default: "")), "")
          if t != "" and d != "" { "**" + t + ":** " + d } else { t + d }
        } else {
          str(item)
        }
        #grid(
          columns: (13pt, 1fr),
          gutter: 5pt,
          align: (center + top, left + top),
          if cm.is_checklist { checkbox-icon(cm.color) } else { accent-bullet(cm.color, size: 4pt) },
          std.block(inset: (bottom: 2.5pt))[#render-rich(item_str, meta: meta)],
        )
      ]
    ]
  ]
}

// 6. render-code(block, meta)
#let render-code(block, meta) = {
  let p = palette(meta)
  let dims = paper-dims(meta.at("_options", default: (:)))
  let theme = if type(block.at("theme", default: none)) == dictionary {
    block.at("theme")
  } else if type(block.at("tema", default: none)) == dictionary {
    block.at("tema")
  } else {
    (:)
  }
  let code_surface = color-from(theme.at("bg", default: none), p.code_bg)
  let code_border = color-from(theme.at("border", default: none), p.code_border)
  let code_header = color-from(theme.at("header_bg", default: none), p.code_header_bg)
  let code_header_text = color-from(theme.at("header_text", default: none), p.code_header_text)
  let lang = safe(block.at("lang", default: block.at("language", default: "txt")), "txt")
  let title = safe(block.at("title", default: block.at("filename", default: "")), "")
  let caption = block.at("caption", default: none)

  let line-count = code-line-count(block)

  set text(hyphenate: false)
  std.block(
    width: 100%,
    inset: 0pt,
    radius: 5pt,
    stroke: (paint: code_border, thickness: 0.8pt),
    fill: code_surface,
    clip: true,
    breakable: line-count > 22,
  )[
    #std.block(
      width: 100%,
      inset: (left: 11pt, right: 11pt, top: 5.5pt, bottom: 5.5pt),
      fill: code_header,
      sticky: true,
    )[
      #if title != "" [
        #text(font: p.font_mono, size: 8pt, weight: "semibold", fill: rgb(226, 232, 240))[#title]
        #h(1fr)
      ]
      #text(font: p.font_mono, size: 7.8pt, weight: "bold", tracking: 0.4pt, fill: code_header_text)[#upper(str(lang))]
    ]
    #std.block(width: 100%, inset: (top: 7pt, bottom: 7pt))[
      #render-code-lines(block, meta, code-size: dims.code_size)
    ]
  ]
  if caption != none and caption != "" {
    v(2pt)
    align(center)[
      #text(font: p.font_title, size: 8.5pt, style: "italic", fill: p.muted)[#render-rich(caption, meta: meta)]
    ]
  }
}

// 7. render-table(block, meta)
#let render-table(block, meta) = {
  let p = palette(meta)
  let columns = block.at("columns", default: block.at("headers", default: ()))
  let rows = block.at("rows", default: ())
  let caption = block.at("caption", default: none)

  if type(columns) != array or columns.len() == 0 {
    std.block(
      inset: 8pt,
      stroke: (paint: p.line, thickness: 0.7pt),
      fill: p.table_body_bg,
    )[
      #text(font: p.font_body, fill: p.table_body_text)[Tabela omitida: columns ausentes.]
    ]
  } else {
    let header_cells = columns.map(col => [
      #set par(justify: false, leading: 0.5em)
      #text(font: p.font_heading, size: 9.5pt, weight: "bold", fill: p.table_header_text)[
        #render-rich(col, meta: meta)
      ]
    ])
    let body_cells = ()
    for row in rows {
      if type(row) == array {
        for cell in row {
          body_cells.push([
            #set par(justify: false, leading: 0.55em)
            #text(size: 9.5pt, fill: p.table_body_text)[#render-rich(cell, meta: meta)]
          ])
        }
      }
    }

    figure(
      caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] },
      kind: table,
    )[
      #build-table(
        columns: columns.len(),
        stroke: (x, y) => (
          top: if y == 0 { (paint: p.primary, thickness: 1.2pt) } else { (paint: p.line, thickness: 0.5pt) },
          bottom: if y == 0 { (paint: p.primary, thickness: 1pt) } else { (paint: p.line, thickness: 0.5pt) },
          left: none,
          right: none,
        ),
        fill: (x, y) => if y == 0 {
          p.table_header_bg
        } else if calc.rem(y, 2) == 0 {
          p.tint
        } else {
          p.table_body_bg
        },
        inset: (x: 7pt, y: 6pt),
        align: left + horizon,
        header-cells: header_cells,
        body-cells: body_cells,
      )
    ]
  }
}

// 8. render-diagram(block, meta)
#let render-diagram(block, meta) = {
  let p = palette(meta)
  let caption = block.at("caption", default: none)
  let title = block.at("title", default: none)
  let framed = block.at("frame", default: true)
  let has_graphic = (
    block.at("svg_file", default: none) != none
      or block.at("resolved_path", default: none) != none
      or (type(block.at("svg", default: none)) == str and block.at("svg", default: "").trim() != "")
  )
  let has_ascii = type(block.at("diagram_text", default: none)) == str and block.at("diagram_text", default: "").trim() != ""

  if has_graphic {
    let inner = if framed {
      box(
        fill: white,
        stroke: (paint: p.line, thickness: 0.7pt),
        inset: 8pt,
        radius: 5pt,
      )[#render-diagram-graphic(block)]
    } else {
      render-diagram-graphic(block)
    }
    figure(
      caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] },
      kind: image,
      inner,
    )
  } else if has_ascii {
    let diagram_box = std.block(
      width: 100%,
      fill: p.tint,
      stroke: (paint: p.line, thickness: 0.8pt),
      radius: 5pt,
      clip: true,
      breakable: true,
    )[
      #std.block(width: 100%, fill: p.primary, inset: (x: 11pt, y: 5pt), sticky: true)[
        #text(font: p.font_title, size: 8pt, weight: "bold", tracking: 0.4pt, fill: white)[
          DIAGRAMA#if title != none and title != "" [ — #render-rich(title, meta: meta, dark: true)]
        ]
      ]
      #std.block(width: 100%, inset: (x: 12pt, y: 10pt))[
        #set par(justify: false, leading: 0.42em)
        #render-diagram-graphic(block)
      ]
    ]
    figure(
      caption: if caption == none or caption == "" { none } else { [#render-rich(caption, meta: meta)] },
      kind: image,
      diagram_box,
    )
  } else {
    std.block(
      width: 100%,
      inset: 10pt,
      fill: p.tint,
      stroke: (paint: p.line, thickness: 0.8pt, dash: "dashed"),
      radius: 4pt,
    )[#render-diagram-graphic(block)]
  }
}

// 9. render-checklist(block, meta)
#let render-checklist(block, meta) = {
  let merged = block
  merged.insert("kind", "checklist")
  render-callout(merged, meta)
}

// 10. render-key-takeaways(block, meta)
#let render-key-takeaways(block, meta) = {
  let merged = block
  merged.insert("kind", "boa_pratica")
  if merged.at("title", default: none) == none {
    merged.insert("title", "Pontos-chave desta parte")
  }
  render-callout(merged, meta)
}

// 11. render-quote(block, meta)
#let render-quote(block, meta) = {
  let p = palette(meta)
  let body_text = block.at("text", default: "")
  let author = block.at("author", default: none)
  let source = block.at("source", default: none)

  std.block(
    width: 100%,
    inset: (left: 12pt, right: 8pt, top: 6pt, bottom: 6pt),
    stroke: (left: (paint: p.accent, thickness: 2.5pt)),
  )[
    #set par(justify: false, leading: 0.65em)
    #text(font: p.font_body, style: "italic", size: 10.5pt, fill: p.heading_muted)[
      "#render-rich(body_text, meta: meta)"
    ]
    #if (author != none and author != "") or (source != none and source != "") [
      #v(3pt)
      #text(font: p.font_title, size: 8.8pt, weight: "semibold", fill: p.muted)[
        — #safe(author, "")#if author != none and source != none [, ]#safe(source, "")
      ]
    ]
  ]
}
