// =========================================================================
// main.typ — Orquestrador de livro_tecnico_v2
// Lê input.json e delega 100% da aparência às 11 funções de theme.typ.
// =========================================================================

#import "helpers.typ": *
#import "theme.typ": *

#let data = json("input.json")
#let raw_meta = data.at("metadata", default: (:))
#let options = data.at("options", default: (:))
#let content = data.at("content", default: ())
#let parts = data.at("parts", default: ())

// Injeta options em meta._options para que render-cover/render-toc/render-part-opening
// possam resolver paper-dims(meta._options) com assinatura limpa de 1-2 argumentos.
#let with-options(m, opts, register_outline: false) = {
  let copy_m = m
  copy_m.insert("_options", opts)
  copy_m.insert("_register_outline", register_outline)
  copy_m
}

#let meta = with-options(raw_meta, options)
#let p = palette(meta)
#set text(font: p.font_body, lang: "pt", region: "br", hyphenate: true)

#let mode = lower(str(meta.at("mode", default: "part"))) // cover | toc | part | book
#let root_heading_numbering = meta.at("heading_numbering", default: none)

// Heading estilizado respeitando heading_numbering e render-rich
#let render-heading(blk, m, heading-offset: 0) = {
  let pal = palette(m)
  let raw_level = blk.at("level", default: 1)
  let level = raw_level + heading-offset
  let title = blk.at("text", default: "")
  let size = if raw_level <= 1 { 16.5pt } else if raw_level == 2 { 13.2pt } else { 11pt }
  let color = if raw_level <= 2 { pal.heading } else { pal.heading_muted }
  let top_gap = if raw_level <= 1 { 7mm } else if raw_level == 2 { 5mm } else { 3.5mm }

  v(top_gap, weak: true)
  block(sticky: true)[
    #show heading: it => {
      let num = if it.numbering != none {
        counter(heading).display(it.numbering) + " "
      } else {
        ""
      }
      text(font: pal.font_heading, size: size, weight: "bold", fill: color)[#num#it.body]
    }
    #heading(level: level)[#render-rich(title, meta: m)]
    #if raw_level == 1 [
      #v(-2pt)
      #line(length: 28mm, stroke: (paint: pal.heading_rule, thickness: 1.8pt))
    ]
  ]
}

// Renderizador de lista padrao com render-rich
#let render-list(blk, m) = {
  let pal = palette(m)
  let items = blk.at("items", default: ())
  let ordered = blk.at("ordered", default: false) or blk.at("style", default: "") == "numbered"
  set par(justify: false, leading: 0.62em)
  for (idx, item) in items.enumerate() {
    let item_str = if type(item) == dictionary {
      let t = safe(item.at("title", default: ""), "")
      let d = safe(item.at("text", default: item.at("body", default: "")), "")
      if t != "" and d != "" { "**" + t + ":** " + d } else { t + d }
    } else {
      str(item)
    }
    grid(
      columns: (14pt, 1fr),
      gutter: 5pt,
      align: (right + top, left + top),
      if ordered {
        text(font: pal.font_heading, size: 9.5pt, weight: "bold", fill: pal.primary)[#(str(idx + 1) + ".")]
      } else {
        accent-bullet(pal.accent, size: 4.2pt)
      },
      block(inset: (bottom: 2.5pt))[#render-rich(item_str, meta: m)],
    )
  }
}

// Loop de blocos delegando componentes editoriais para theme.typ
#let render-content-blocks(blocks, m, heading-offset: 0) = [
  #let pal = palette(m)
  #for blk in blocks {
    let t = lower(str(blk.at("type", default: "")))

    if t == "heading" {
      render-heading(blk, m, heading-offset: heading-offset)
    } else if t == "paragraph" {
      par[#render-rich(blk.at("text", default: ""), meta: m)]
    } else if t == "list" {
      render-list(blk, m)
    } else if t == "callout" {
      render-callout(blk, m)
    } else if t == "code" {
      render-code(blk, m)
    } else if t == "table" {
      render-table(blk, m)
    } else if t == "diagram" or t == "image" {
      render-diagram(blk, m)
    } else if t == "checklist" {
      render-checklist(blk, m)
    } else if t == "key_takeaways" or t == "summary" {
      render-key-takeaways(blk, m)
    } else if t == "quote" {
      render-quote(blk, m)
    } else if t == "divider" {
      v(2mm)
      align(center)[#line(length: 40%, stroke: (paint: pal.line, thickness: 0.8pt))]
      v(2mm)
    } else if t == "pagebreak" {
      pagebreak()
    }

    v(2.8mm)
  }
]

// =========================================================================
// MODO 1: COVER
// =========================================================================
#if mode == "cover" [
  #render-cover(meta)
]

// =========================================================================
// MODO 2: TOC
// =========================================================================
#if mode == "toc" [
  #render-toc(meta, content)
]

// =========================================================================
// MODO 3: PART
// =========================================================================
#if mode == "part" [
  #if meta.at("include_cover", default: false) [
    #render-cover(meta)
  ]
  #if meta.at("include_toc", default: false) [
    #let toc_blocks = data.at("toc_content", default: ())
    #render-toc(meta, toc_blocks)
  ]
  #render-part-opening(meta, content)
  #apply-page-setup(meta, options, [
    #render-content-blocks(content, meta)
  ])
]

// =========================================================================
// MODO 4: BOOK (Livro completo unificado)
// =========================================================================
#if mode == "book" [
  #if meta.at("include_cover", default: true) [
    #render-cover(meta)
  ]

  #if meta.at("include_toc", default: true) [
    #render-toc(meta, ())
  ]

  #for part in parts {
    let p_raw_meta = part.at("metadata", default: (:))
    let p_content = part.at("content", default: ())

    // Herda paleta/fontes/titulo/heading_numbering do livro raiz quando ausentes na parte
    let merged_meta = raw_meta
    for (k, v) in p_raw_meta {
      merged_meta.insert(k, v)
    }
    if not p_raw_meta.keys().contains("heading_numbering") {
      merged_meta.insert("heading_numbering", root_heading_numbering)
    }
    let p_meta = with-options(merged_meta, options, register_outline: true)

    render-part-opening(p_meta, p_content)
    apply-page-setup(p_meta, options, [
      #render-content-blocks(p_content, p_meta, heading-offset: 2)
      #pagebreak(weak: true)
    ])
  }
]
