// havoc: la veste grafica della linea Heroic Havoc.
//
// Misurata su Heroic Havoc 1.6 (PDF pubblicato, 5.5 x 8.5 in), vedi
// PIPELINE.md, sezione "Veste grafica". Tutte le misure sono opzioni
// (valori in theme.yml, eccezioni nel file libro).
//
// Font (OFL, in fonts/): Alegreya per testo, titoli, tabelle e numeri di
// pagina; Jolly Lodger per il titolo in copertina; Almendra SC per il
// sottotitolo.

#import "/lib/mdtb.typ": *
#import "/themes/plain/theme.typ": credits-block, also-by, _opt

#let opt(o, key, default) = o.at(key, default: default)

#let horizontalrule = v(0.6em)

// Pallino degli elenchi: un cerchio pieno, come il ● dell'originale.
#let _bullet(o) = box(baseline: -0.25em, circle(radius: opt(o, "bullet_radius", 2.1pt), fill: black))

// Piè di pagina: solo il numero, centrato.
#let _footer(o) = context {
  set text(font: opt(o, "font", "Alegreya"), size: opt(o, "folio_size", 16pt), weight: 700)
  align(center, counter(page).display())
}

// Testo scalato alla larghezza `width` (il titolo e il sottotitolo del
// frontespizio sono larghi uguali, come in Heroic Havoc 1.6).
// `stroke` ispessisce il tratto (l'originale ha un grassetto simulato).
#let _fit(body, font, width, base: 72pt, stroke: 0pt) = context {
  let w = measure(text(font: font, size: base, body)).width
  let size = base * (width / w)
  text(font: font, size: size, hyphenate: false,
    stroke: if stroke > 0pt { (size / base) * stroke + black } else { none }, body)
}

// Frontespizio: titolo in Jolly Lodger e sottotitolo in Almendra SC, larghi
// uguali; versione, data e badge CC BY-SA in basso.
#let title-page(meta, o) = page(header: none, footer: none, {
  set align(center)
  set par(justify: false, leading: 0pt, spacing: 0pt)
  let width = opt(o, "title_width", 283pt)
  v(opt(o, "title_drop", 0.95in))
  _fit(meta.title, opt(o, "title_font", "Jolly Lodger"), width, stroke: opt(o, "title_stroke", 1.2pt))
  if meta.subtitle != none {
    v(opt(o, "subtitle_gap", -12pt))
    _fit(meta.subtitle, opt(o, "subtitle_font", "Almendra SC"), width, base: 22pt,
      stroke: opt(o, "subtitle_stroke", 0.5pt))
  }
  v(1fr)
  set text(size: opt(o, "font_size", 10pt))
  set par(spacing: 18pt)
  let version = opt(o, "version", none)
  if version != none { par[versione #version] }
  par(opt(o, "date", str(meta.year)))
  if opt(o, "license_badge", true) { image("assets/cc-by-sa.png", width: 93pt) }
  v(opt(o, "title_foot", 0.25in))
})

// Colophon (retro del frontespizio): crediti e licenza dal file libro.
#let colophon-page(meta, o) = page(header: none, footer: none, {
  v(1fr)
  credits-block(meta)
})

// Sommario: titolo come un capitolo, voci in grassetto con puntini.
#let contents-page(meta, o) = page(header: none, footer: none, {
  if opt(o, "contents", true) {
    block(below: opt(o, "chapter_below", 22pt), text(weight: 900, size: opt(o, "chapter_size", 16pt),
      opt(o, "contents_title", "Sommario")))
    show outline.entry: set text(weight: 700)
    set outline.entry(fill: repeat([.], gap: 0.5pt))
    outline(title: none, depth: opt(o, "contents_depth", 1))
  }
})

#let book(meta, body) = {
  setup(meta)
  let o = meta.options
  _opt.update(o)
  let (tw, th) = meta.trim
  let b = meta.bleed
  let m = opt(o, "margins", (:))
  let inside = m.at("inside", default: 0.4in)
  let outside = m.at("outside", default: 0.4in)
  let top = m.at("top", default: 1in)
  let bottom = m.at("bottom", default: 1.1in)
  let size = opt(o, "font_size", 10pt)

  set document(title: meta.full_title, author: if meta.author != none { meta.author } else { () })
  set page(
    width: tw + b, height: th + 2 * b,
    margin: (inside: inside, outside: outside + b, top: top + b, bottom: bottom + b),
    footer-descent: opt(o, "folio_descent", 26pt),
    footer: _footer(o),
  )
  set text(font: opt(o, "font", "Alegreya"), weight: opt(o, "body_weight", 500), size: size,
    lang: meta.lang, hyphenate: opt(o, "hyphenate", false), top-edge: "ascender", bottom-edge: "descender")
  set par(justify: opt(o, "justify", false), leading: opt(o, "leading", 2.3pt),
    spacing: opt(o, "paragraph_spacing", 14.4pt))
  set strong(delta: 200)

  set list(marker: _bullet(o), indent: opt(o, "list_indent", 14pt), body-indent: opt(o, "list_body_indent", 14pt),
    spacing: opt(o, "list_spacing", auto))
  set enum(indent: opt(o, "list_indent", 14pt), body-indent: 8pt)

  // Citazioni: corsivo rientrato, senza filetto.
  show quote.where(block: true): it => block(above: 1em, below: 1em, inset: (left: 1.2em),
    text(style: "italic", it.body))

  // Tabelle: intestazione in grassetto senza fondo, righe alterne grigie
  // (la prima riga di dati è grigia), nessun filetto. Testo a 10 pt; dalle
  // cinque colonne in su a 8 pt, come nell'originale.
  let shade = rgb(opt(o, "table_shade", "#efefef"))
  set table(stroke: none, inset: (x: opt(o, "table_inset_x", 6pt), y: opt(o, "table_inset_y", 6.5pt)),
    fill: (x, y) => if y > 0 and calc.odd(y) { shade })
  set table.cell(breakable: false)
  show table: set align(start)
  show table: set par(justify: false, leading: opt(o, "table_leading", 2.3pt))
  show table.cell.where(y: 0): set text(weight: 700)
  show table: it => {
    let wide = it.columns.len() >= opt(o, "table_small_from", 5)
    set text(size: if wide { opt(o, "table_small_size", 8pt) } else { size })
    it
  }
  show figure: set block(above: 12pt, below: 12pt)
  show figure.caption: set text(size: 0.9em, style: "italic")
  show image: it => fit-image(it, max-height: th - top - bottom - 0.5in)

  // Titoli: Alegreya Black 16 (capitolo), ExtraBold 14, Bold 12, Bold 10.
  let chapter-break = opt(o, "chapter_break", true)
  show heading.where(level: 1): it => {
    if chapter-break { pagebreak(weak: true) }
    block(above: opt(o, "chapter_above", 22pt), below: opt(o, "chapter_below", 22pt), sticky: true,
      text(weight: 900, size: opt(o, "chapter_size", 16pt), hyphenate: false, it.body))
  }
  show heading.where(level: 2): it => block(above: opt(o, "h2_above", 22pt), below: opt(o, "h2_below", 12pt),
    sticky: true, text(weight: 800, size: opt(o, "h2_size", 14pt), hyphenate: false, it.body))
  show heading.where(level: 3): it => block(above: opt(o, "h3_above", 18pt), below: opt(o, "h3_below", 10pt),
    sticky: true, text(weight: 700, size: opt(o, "h3_size", 12pt), hyphenate: false, it.body))
  show heading.where(level: 4): it => block(above: 14pt, below: 8pt, sticky: true,
    text(weight: 700, size: size, it.body))

  if opt(o, "title_page", true) {
    title-page(meta, o)
    if opt(o, "colophon", true) { colophon-page(meta, o) }
    contents-page(meta, o)
  }
  body
}
