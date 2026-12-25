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
| Il testo dell'SRD | i sorgenti in `../testi/` |
| Quali titoli entrano nell'SRD | `../catalogo.yml`, poi `navbar` e `sidebar` in `_quarto.yml` |
| Come il regolamento si divide in pagine | `PAGINE` in `../strumenti/genera_srd.py`, poi `sidebar` in `_quarto.yml` |
| Font, colori, tabelle | `assets/havoc.scss`, `assets/chiaro.scss`, `assets/scuro.scss` |

Le pagine in `srd/` sono generate a ogni compilazione e non vanno in git.
Oltre al regolamento, l'SRD contiene ogni supplemento, ambientazione e
gazetteer (e ogni altro regolamento) che in `catalogo.yml` ha un sorgente in
`testi/` e un file libro: una pagina per capitolo in `srd/<id>/`. Per un titolo nuovo servono la sua
barra laterale e le voci di menu in `_quarto.yml` (senza la barra la
compilazione si ferma e lo dice). Un titolo in stato `bozza` resta fuori
dall'SRD.

I PDF da scaricare sono i libri impaginati con md-typst-book; in locale si
creano con:

```sh
python3 strumenti/genera_srd.py --pdf
```

`.github/workflows/sito.yml` compila il sito sulle PR e lo pubblica su GitHub
Pages a ogni modifica su `main`.
