# Sito di Heroic Havoc

Vetrina dei libri e SRD, compilati con [Quarto](https://quarto.org) a partire
dal modello [quarto_website](https://github.com/zeruhur/quarto_website).

```sh
quarto preview sito    # anteprima locale
quarto render sito     # compila in sito/_site/
```

| Per cambiare | File |
| --- | --- |
| I libri in vetrina, i link, le descrizioni | `titoli-ufficiali.yml`, `titoli-terzi.yml` |
| I numeri di Arcane Almanac | `numeri-almanac.yml` |
| Le copertine (480 px di larghezza, 2:3) | `assets/copertine/` |
| Il testo dell'SRD | `../testi/regolamento/heroic-havoc.md` |
| Come l'SRD si divide in pagine | `PAGINE` in `../strumenti/genera_srd.py`, poi `sidebar` in `_quarto.yml` |
| Font, colori, tabelle | `assets/havoc.scss`, `assets/chiaro.scss`, `assets/scuro.scss` |

Le pagine in `srd/` sono generate a ogni compilazione e non vanno in git. Il
PDF dell'SRD è il libro impaginato con md-typst-book; in locale si crea con:

```sh
mkdir -p sito/srd
md-typst-book build impaginazione/libri/heroic-havoc.yml -o sito/srd/heroic-havoc-srd.pdf
```

`.github/workflows/sito.yml` compila il sito sulle PR e lo pubblica su GitHub
Pages a ogni modifica su `main`.
