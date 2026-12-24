# Heroic Havoc

Sorgenti Markdown di **Heroic Havoc**, il gioco d'avventura fantasy in
solitario di Ruolatori Solitari, e dei suoi supplementi, ambientazioni e
gazetteer, con la pipeline che li impagina in PDF digitale e di stampa con
[md-typst-book](https://github.com/zeruhur/md-typst-book).

| Titolo | Tipo | Sorgente | File libro |
| --- | --- | --- | --- |
| Heroic Havoc | regolamento | `testi/regolamento/heroic-havoc.md` | `impaginazione/libri/heroic-havoc.yml` |
| Sovereign Havoc | supplemento | `testi/supplementi/sovereign-havoc.md` | `impaginazione/libri/sovereign-havoc.yml` |
| Marches Havoc | supplemento (bozza) | `testi/supplementi/marches-havoc.md` | `impaginazione/libri/marches-havoc.yml` |
| Arcanastrum | ambientazione | `testi/ambientazioni/arcanastrum.md` | `impaginazione/libri/arcanastrum.yml` |
| Bjornfell | ambientazione | `testi/ambientazioni/bjornfell.md` | `impaginazione/libri/bjornfell.yml` |
| Síantír, le Isole di Nebbia | ambientazione | `testi/ambientazioni/siantir.md` | `impaginazione/libri/siantir.yml` |
| Le Paludi Maledette | gazetteer | `testi/gazetteer/paludi-maledette.md` | `impaginazione/libri/paludi-maledette.yml` |
| La Foresta Incantata | gazetteer | `testi/gazetteer/foresta-incantata.md` | `impaginazione/libri/foresta-incantata.yml` |
| L'Oasi di Nalshaghrik | gazetteer | `testi/gazetteer/oasi-di-nalshaghrik.md` | `impaginazione/libri/oasi-di-nalshaghrik.yml` |

Il mondo (Threnavir, con i continenti e le regioni ancora da sviluppare) è
descritto in `mondo/`; i modelli per i capitoli nuovi sono in `modelli/`.

## Impaginare un titolo

```sh
pip install git+https://github.com/zeruhur/md-typst-book   # serve anche pandoc >= 3.1
md-typst-book build impaginazione/libri/arcanastrum.yml           # PDF digitale
md-typst-book build --print impaginazione/libri/arcanastrum.yml   # PDF di stampa
```

Stati dei titoli, convenzioni del Markdown, tema e rilasci:
[PIPELINE.md](PIPELINE.md).

## Sito e SRD

La vetrina e l'SRD sono in `sito/`, compilati con Quarto; l'SRD si genera dal
sorgente del regolamento. Istruzioni: [sito/README.md](sito/README.md).

## Licenza

I testi sono rilasciati con licenza Creative Commons Attribuzione -
Condividi allo stesso modo 4.0 Internazionale (CC BY-SA 4.0), come indicato
in ciascun titolo.
