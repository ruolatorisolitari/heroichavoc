// havoc: la veste grafica della linea Heroic Havoc.
//
// Misurata sui PDF pubblicati, 6 x 9 in (vedi PIPELINE.md, "Veste
// grafica"): Bjornfell 1.0 e Heroic Havoc 1.6 per i manuali e le
// ambientazioni (questo tema), Le Paludi Maledette 1.0 per i gazetteer
// (tema havoc-gazetteer, che estende questo). Le misure sono opzioni:
// valori in theme.yml, eccezioni nel file libro.
//
// Font (OFL, in fonts/): Alegreya per testo, titoli, tabelle e numeri di
// pagina; Jolly Lodger per i titoli del frontespizio; Almendra SC per il
// sottotitolo dei manuali.

#import "/lib/mdtb.typ": *
#import "/themes/plain/theme.typ": also-by, _opt

#let opt(o, key, default) = o.at(key, default: default)

#let horizontalrule = v(0.6em)

// Pallino degli elenchi: un cerchio pieno, come il ● (Arial) degli originali.
#let _bullet(o) = box(baseline: -0.22em, circle(radius: opt(o, "bullet_radius", 2.3pt), fill: black))

// Numero di pagina: Alegreya Bold 16, centrato.
#let _footer(o) = context {
  set text(font: opt(o, "font", "Alegreya"), size: opt(o, "folio_size", 16pt), weight: 700,
    top-edge: "baseline", bottom-edge: "baseline")
  align(center, counter(page).display())
}

// Testo scalato alla larghezza `width` (Heroic Havoc 1.6: titolo e
// sottotitolo larghi uguali). `stroke` ispessisce il tratto.
#let _fit(body, font, width, base: 72pt, stroke: 0pt) = context {
  let w = measure(text(font: font, size: base, body)).width
  let size = base * (width / w)
  text(font: font, size: size, hyphenate: false,
    stroke: if stroke > 0pt { (size / base) * stroke + black } else { none }, body)
}

// Riga centrata con la linea di base a `y` dal taglio superiore (le
// posizioni del frontespizio sono misurate così sugli originali).
#let _at(y, body) = context {
  let (x0, y0) = trim-origin()
  let (tw, th) = meta.get().trim
  place(top + left, dx: x0, dy: y0 + y, box(width: tw, align(center,
    text(top-edge: "baseline", bottom-edge: "baseline", body))))
}

#let _badge(o, y) = if opt(o, "license_badge", true) {
  _at(y, box(baseline: 100%, image("assets/cc-by-sa.png", width: 92pt)))
}

// Frontespizio dei manuali e delle ambientazioni (Bjornfell 1.0): titolo
// Jolly Lodger 72, sottotitolo Almendra SC 22, "Heroic Havoc" in Jolly
// Lodger 40 se `title_line` è vero, versione e data, badge CC BY-SA.
// `title_fit` (Heroic Havoc 1.6): titolo e sottotitolo larghi uguali.
#let _title-core(meta, o) = {
  let tf = opt(o, "title_font", "Jolly Lodger")
  let sf = opt(o, "subtitle_font", "Almendra SC")
  let fit = opt(o, "title_fit", none)
  if fit != none {
    _at(203pt, _fit(meta.title, tf, fit, stroke: 1.2pt))
    if meta.subtitle != none { _at(236pt, _fit(meta.subtitle, sf, fit, base: 22pt, stroke: 0.5pt)) }
  } else {
    // `title_lines` (Síantír): titolo su due righe, la seconda in Jolly
    // Lodger più piccolo; sottotitolo e "Heroic Havoc" scendono di conseguenza.
    let lines = opt(o, "title_lines", none)
    let dy = 0pt
    if lines != none {
      _at(203pt, text(font: tf, size: opt(o, "title_size", 72pt), lines.at(0)))
      dy = opt(o, "title_second_gap", 50pt)
      _at(203pt + dy, text(font: tf, size: opt(o, "title_second_size", 44pt), lines.at(1)))
    } else {
      _at(203pt, text(font: tf, size: opt(o, "title_size", 72pt), meta.title))
    }
    if meta.subtitle != none { _at(259pt + dy, text(font: sf, size: 22pt, meta.subtitle)) }
    if opt(o, "title_line", false) { _at(307pt + dy, text(font: tf, size: 40pt, "Heroic Havoc")) }
  }
  let v = opt(o, "version", none)
  set text(size: 10pt)
  if v != none { _at(405.8pt, [versione #v]) }
  _at(433.5pt, opt(o, "date", str(meta.year)))
  _badge(o, 452pt)
}

// Frontespizio dei gazetteer (Le Paludi Maledette 1.0): titolo Alegreya
// Black 26; il sottotitolo ("Un gazetteer per", Alegreya SemiBold 14)
// seguito da "Heroic Havoc" in Jolly Lodger 20; "versione X - data", badge.
#let _title-gazetteer(meta, o) = {
  _at(136.6pt, text(weight: 900, size: 26pt, meta.title))
  if meta.subtitle != none {
    _at(173.2pt, [#text(weight: 600, size: 14pt, meta.subtitle) #text(font: opt(o, "title_font", "Jolly Lodger"), size: 20pt, "Heroic Havoc")])
  }
  let v = opt(o, "version", none)
  let d = opt(o, "date", str(meta.year))
  _at(346.4pt, text(size: 10pt, if v != none [versione #v - #d] else [#d]))
  _badge(o, 365pt)
}

#let title-page(meta, o) = page(header: none, footer: none, margin: 0pt, {
  if opt(o, "title_style", "core") == "gazetteer" { _title-gazetteer(meta, o) } else { _title-core(meta, o) }
})

// Crediti come negli originali: in corpo testo, sotto il sommario.
#let credits-block(meta) = {
  set par(justify: false)
  [(CC) #meta.year Ruolatori Solitari]
  if meta.credits != none { parbreak(); meta.credits }
  if meta.license != none { parbreak(); meta.license }
}

// Sommario: titolo come un capitolo, voci Alegreya Bold 10 ogni 16.6 pt
// con i puntini; sotto, crediti e licenza (`credits: contents`), come in
// Bjornfell e nei gazetteer. Ha il numero di pagina. Sta sempre su una
// pagina sola: se le voci sono troppe, si stringono (prima l'interlinea,
// poi il corpo) finché crediti e licenza non entrano.
#let _contents-body(meta, o, spacing, size) = {
  if opt(o, "contents", true) {
    block(below: opt(o, "chapter_below", 15.4pt), text(weight: 900, size: opt(o, "chapter_size", 16pt),
      opt(o, "contents_title", "Sommario")))
    show outline.entry: set text(weight: 700, size: size)
    show outline.entry: set block(spacing: spacing)
    set outline.entry(fill: repeat([.], gap: 0.5pt))
    outline(title: none, depth: opt(o, "contents_depth", 1))
  }
  if opt(o, "credits", "contents") == "contents" {
    v(opt(o, "credits_gap", 24pt))
    v(1fr)
    credits-block(meta)
    v(opt(o, "credits_foot", 4pt))
  }
}

#let contents-page(meta, o) = page(layout(region => {
  let sp = opt(o, "contents_spacing", 2.99pt)
  let steps = ((sp, 10pt), (2pt, 10pt), (1pt, 10pt), (0pt, 10pt), (0pt, 9pt), (-1pt, 9pt), (-1pt, 8pt))
  let pick = steps.last()
  for (s, z) in steps {
    if measure(block(width: region.width, _contents-body(meta, o, s, z))).height <= region.height {
      pick = (s, z)
      break
    }
  }
  _contents-body(meta, o, pick.at(0), pick.at(1))
}))

// Paragrafo da non spezzare (filter.lua, file .interi).
#let par-intero(body) = context block(breakable: false, above: par.spacing, below: par.spacing, body)

// Illustrazioni (classi sulle immagini del sorgente, vedi filter.lua),
// con le misure di Bjornfell 1.0: scena a tutta colonna (339 x 194 pt),
// tondo da 175-185 pt, tavola quadrata a tutta colonna su una pagina sua,
// mappa a pagina intera al vivo.
#let ill-banner(path) = block(above: 14pt, below: 14pt, breakable: false, width: 100%,
  image(path, width: 100%))

#let ill-vignetta(path) = context block(above: 14pt, below: 14pt, breakable: false, width: 100%,
  align(center, image(path, width: _opt.get().at("vignetta_size", default: 185pt))))

#let ill-tavola(path) = {
  pagebreak(weak: true)
  block(width: 100%, height: 100%, breakable: false, align(center + horizon, image(path, width: 100%)))
  pagebreak(weak: true)
}

#let ill-mappa(path) = {
  pagebreak(weak: true)
  page(header: none, footer: none, margin: 0pt,
    image(path, width: 100%, height: 100%, fit: "cover"))
}

#let book(meta, body) = {
  setup(meta)
  let o = meta.options
  _opt.update(o)
  let (tw, th) = meta.trim
  let b = meta.bleed
  let m = opt(o, "margins", (:))
  let inside = m.at("inside", default: 46.3pt)
  let outside = m.at("outside", default: 46.3pt)
  let top = m.at("top", default: 46.3pt)
  let bottom = m.at("bottom", default: 103pt)
  let size = opt(o, "font_size", 10pt)

  set document(title: meta.full_title, author: if meta.author != none { meta.author } else { () })
  set page(
    width: tw + b, height: th + 2 * b,
    margin: (inside: inside, outside: outside + b, top: top + b, bottom: bottom + b),
    // la linea di base del numero sta a folio_baseline dal taglio superiore
    footer-descent: opt(o, "folio_baseline", 573.2pt) - (th - bottom),
    footer: _footer(o),
  )
  set text(font: opt(o, "font", "Alegreya"), weight: opt(o, "body_weight", 500), size: size,
    lang: meta.lang, hyphenate: opt(o, "hyphenate", false), top-edge: "ascender", bottom-edge: "descender")
  set par(justify: opt(o, "justify", false), leading: opt(o, "leading", 2.04pt),
    spacing: opt(o, "paragraph_spacing", 14.09pt))
  set strong(delta: 200)
  // Niente righe isolate in cima o in fondo alla pagina; una voce di
  // elenco non si spezza tra due pagine (sono brevi: un pezzo di due righe
  // in cima alla pagina sembra una riga orfana). I pezzi di due righe dei
  // paragrafi lunghi li trova strumenti/controlla_pdf.py; si sistemano con
  // ::: {.keep} nel sorgente.
  set text(costs: (widow: 1000%, orphan: 1000%))
  // Elenchi brevi (fino a `list_keep_items` voci, come le schede delle
  // creature) tutti sulla stessa pagina; in quelli lunghi ogni voce resta
  // intera.
  show list: it => if it.children.len() <= opt(o, "list_keep_items", 6) {
    block(breakable: false, it)
  } else {
    context {
      let gap = if it.tight { par.leading } else { par.spacing }
      for c in it.children { block(breakable: false, above: gap, below: gap, list(tight: it.tight, c)) }
    }
  }

  set list(marker: _bullet(o), indent: opt(o, "list_indent", 15pt), body-indent: opt(o, "list_body_indent", 16.1pt),
    spacing: opt(o, "list_spacing", auto))
  set enum(indent: opt(o, "list_indent", 15pt), body-indent: 8pt)

  // Citazioni: corsivo rientrato, senza filetto.
  show quote.where(block: true): it => block(above: 1em, below: 1em, inset: (left: 1.2em),
    text(style: "italic", it.body))

  // Tabelle (composte da filter.lua, che legge corpo e spaziatura dalle
  // opzioni table_*): intestazione in grassetto senza fondo, righe alterne
  // grigie (la prima riga di dati è grigia), nessun filetto, interlinea
  // stretta.
  let shade = rgb(opt(o, "table_shade", "#efefef"))
  set table(stroke: none, fill: (x, y) => if y > 0 and calc.odd(y) { shade })
  set table.cell(breakable: false)
  show table: set par(justify: false, leading: opt(o, "table_leading", 0pt))
  show table.cell.where(y: 0): set text(weight: 700)
  show table: it => block(above: opt(o, "table_above", 14pt), below: opt(o, "table_below", 14pt), it)
  show figure: set block(above: 12pt, below: 12pt)
  show figure.caption: set text(size: 0.9em, style: "italic")
  show image: it => fit-image(it, max-height: th - top - bottom - 0.5in)

  // Titoli: capitolo Alegreya Black 16; livello 2 a 14 pt (Black nei
  // manuali, ExtraBold nei gazetteer: h2_weight); livello 3 Bold 12.
  let chapter-break = opt(o, "chapter_break", true)
  show heading.where(level: 1): it => {
    if chapter-break { pagebreak(weak: true) }
    block(above: opt(o, "chapter_above", 20pt), below: opt(o, "chapter_below", 15.4pt), sticky: true,
      text(weight: 900, size: opt(o, "chapter_size", 16pt), hyphenate: false, it.body))
  }
  show heading.where(level: 2): it => block(above: opt(o, "h2_above", 20pt), below: opt(o, "h2_below", 14.8pt),
    sticky: true, text(weight: opt(o, "h2_weight", 900), size: opt(o, "h2_size", 14pt), hyphenate: false, it.body))
  show heading.where(level: 3): it => block(above: opt(o, "h3_above", 18pt), below: opt(o, "h3_below", 12pt),
    sticky: true, text(weight: 700, size: opt(o, "h3_size", 12pt), hyphenate: false, it.body))
  show heading.where(level: 4): it => block(above: 14pt, below: 8pt, sticky: true,
    text(weight: 700, size: size, it.body))

  if opt(o, "title_page", true) {
    title-page(meta, o)
    contents-page(meta, o)
  }
  body
}
