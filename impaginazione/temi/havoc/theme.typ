// havoc: tema della linea Heroic Havoc, costruito su plain.
// Per ora cambia solo i titoli: capitoli in maiuscolo con un filetto
// nel colore d'accento, titoli di livello 2 nel colore d'accento.
#import "/themes/plain/theme.typ": *
#import "/themes/plain/theme.typ" as plain

#let book(meta, body) = {
  let o = meta.options
  let accent = rgb(o.at("accent", default: "#000000"))
  let hf = o.at("heading_font", default: "Libertinus Serif")
  plain.book(meta, {
    show heading.where(level: 1): it => {
      pagebreak(weak: true, to: if o.at("chapter_start", default: "next") == "odd" { "odd" })
      v(o.at("chapter_drop", default: 1.2in))
      text(font: hf, size: o.at("chapter_size", default: 22pt), weight: 700, upper(it.body))
      block(above: 8pt, below: 0.4in, line(length: 30%, stroke: 2pt + accent))
    }
    show heading.where(level: 2): set text(fill: accent)
    body
  })
}
