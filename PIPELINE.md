# Pipeline redazionale di Heroic Havoc

Riferimento per chi lavora sulla linea (persone o Claude). Stesso schema
della pipeline di Loner (`zotiquestgames/loner`, `_layout/HANDOFF.md`), con
l'impaginazione affidata a
[md-typst-book](https://github.com/zeruhur/md-typst-book) invece che a uno
script interno. Aggiorna "Stato" e "Prossimi passi" quando il lavoro va avanti.

## 1. Principi

- **Questo repo è la fonte di verità.** Il testo di ogni titolo vive qui in
  Markdown. Google Docs e Affinity Publisher restano solo come archivio
  delle edizioni già pubblicate.
- **Un file libro per titolo** (`impaginazione/libri/<id>.yml`): unica fonte
  dei dati di impaginazione (titolo, sorgente, tema, crediti, licenza,
  copertina, tavole, retro).
- **Impaginazione su richiesta.** Un comando produce il PDF digitale e
  quello di stampa con abbondanza; nessun lavoro manuale in Affinity.
- **Il catalogo** (`catalogo.yml`) dice a che punto è ogni titolo.
- **Lingua:** testi, documentazione e messaggi di commit in italiano.

## 2. Struttura del repo

```
testi/                    sorgenti dei titoli, uno per file
  regolamento/            Heroic Havoc
  supplementi/            Sovereign Havoc, Marches Havoc
  ambientazioni/          Arcanastrum, Bjornfell, Síantír
  gazetteer/              Paludi Maledette, Foresta Incantata, Oasi di Nalshaghrik
bozze/                    supplementi nuovi in lavorazione
mondo/                    bibbia del mondo, non si impagina: Threnavir, proposte di espansione
modelli/                  modelli di capitolo: ambientazione, gazetteer, fazione, isola, città
impaginazione/
  libri/<id>.yml          file libro di md-typst-book, uno per titolo
  temi/havoc/             tema della linea (theme.typ, theme.yml, fonts/)
  copertine/<id>.pdf      copertina dell'edizione digitale (una pagina, 6 x 9 in)
  arte/<id>/              illustrazioni e mappe usate come tavole
strumenti/                script di servizio (normalizza_gdocs.py)
catalogo.yml              stato redazionale dei titoli
.github/workflows/        compila.yml (controllo), rilascio-libro.yml (release)
```

## 3. Stati di un titolo

In ordine, come in `catalogo.yml`:

| Stato | Dove sta il testo | Cosa serve per passare al successivo |
| --- | --- | --- |
| `idea` | una riga in `catalogo.yml` o una nota in `mondo/` | un'impostazione decisa |
| `bozza` | `bozze/<id>.md` | testo completo |
| `revisione` | `bozze/<id>.md` | rilettura e prove di gioco chiuse |
| `impaginazione` | `testi/<tipo>/<id>.md` con `impaginazione/libri/<id>.yml` | bozza di stampa approvata |
| `pronto` | come sopra | release finale creata, file per i negozi pronti |
| `pubblicato` | come sopra | in vendita |

Il passaggio da `revisione` a `impaginazione` sposta il file da `bozze/` a
`testi/` (con `git mv`, così la storia resta) e crea il file libro.

## 4. Scrivere un sorgente

Markdown di pandoc. Convenzioni:

- Blocco YAML in testa con `title` (e, se serve, `frontespizio`: note di
  versione e crediti dell'originale). Pandoc non lo stampa.
- `#` apre un capitolo (pagina nuova, voce nel sommario). `##` e `###` sono
  sezioni e sottosezioni.
- Niente sommario a mano e niente numeri di pagina: l'indice lo genera
  l'impaginazione.
- Tabelle a barre verticali (pipe table). Le tabelle d6 e d66 restano
  tabelle normali.
- `{{< pagebreak >}}` su una riga sola: salto pagina. `::: {.keep}` ... `:::`:
  contenuto tenuto sulla stessa pagina.
- Immagini: `![didascalia](../../impaginazione/arte/<id>/file.png)`, oppure
  meglio come tavole nel file libro (`plates`), così il Markdown resta pulito.
- Dove un'illustrazione dell'edizione originale manca, il segnaposto è
  `<!-- illustrazione: imageN -->`.

Un testo che arriva da Google Docs (File > Scarica > Markdown) si ripulisce
con:

```sh
python3 strumenti/normalizza_gdocs.py testi/<tipo>/<id>.md
```

Toglie il sommario manuale, i titoli vuoti, il grassetto sui titoli, gli
ancoraggi `{#...}` e le immagini in base64, e sposta il frontespizio nel
blocco YAML. Il testo dei capitoli non cambia. Rieseguirlo non fa danni.

## 5. Impaginare

Installazione, una volta sola (Python 3.10 o successivo, pandoc 3.1 o
successivo):

```sh
pip install git+https://github.com/zeruhur/md-typst-book
```

Compilare:

```sh
md-typst-book build impaginazione/libri/arcanastrum.yml
# -> impaginazione/libri/build/arcanastrum.pdf   (digitale, 6 x 9 in)
md-typst-book build --print impaginazione/libri/arcanastrum.yml
# -> edizione di stampa: 6.125 x 9.25 in, abbondanza, pagine pari, controllo margini KDP
md-typst-book build impaginazione/libri/arcanastrum.yml -o /tmp/arcanastrum.pdf
```

Riferimento completo delle chiavi del file libro:
[docs/book-file.md](https://github.com/zeruhur/md-typst-book/blob/main/docs/book-file.md).
Le più usate qui: `credits` (obbligatori nella pratica: ogni volume
accredita testi, mappe e illustrazioni, copertina compresa), `cover`,
`plates`, `back_matter`, `options`.

### Senza computer

Scheda Actions del repo (anche dall'app mobile di GitHub):

- **Compila i libri** gira da sola su ogni PR che tocca `testi/` o
  `impaginazione/` e lascia i PDF di tutti i titoli tra gli artefatti.
- **Rilascio libro** > Run workflow > id del libro e versione: compila le
  due edizioni e le allega alla release `<id>-<versione>` (pre-release
  finché non spunti "finale").

## 6. Tema della linea

`impaginazione/temi/havoc/` estende il tema `plain` di md-typst-book:
sommario in italiano, titoli dei capitoli in maiuscolo con un filetto
rosso scuro, titoli di livello 2 nello stesso colore. È **provvisorio**:
usa i font incorporati in Typst (Libertinus) e non riproduce ancora la
veste dei titoli pubblicati.

Per definirlo: misurare un PDF pubblicato (pagina, margini, font e corpi,
titoli, piè di pagina, tabelle), mettere i font liberi in
`temi/havoc/fonts/` (file statici, licenza OFL o simile) e riscrivere
`theme.typ` partendo da `docs/themes.md` di md-typst-book. I font con
licenza commerciale restano fuori dal repo e si passano con `$MDTB_FONTS`.

## 7. Stato (2026-12-06)

- Importati i sorgenti dei nove titoli, ripuliti dalle esportazioni di
  Google Docs. Tutti si compilano, edizione digitale e di stampa, senza
  avvisi sui margini KDP (pagine dell'edizione digitale: Heroic Havoc 73,
  Sovereign Havoc 81, Marches Havoc 33, Arcanastrum 37, Bjornfell 60,
  Síantír 60, Paludi Maledette 38, Foresta Incantata 25, Oasi di
  Nalshaghrik 26).
- La Foresta Incantata viene dall'edizione 1.0 (cartella `markdown/` del
  Drive, dicembre 2024), più recente della bozza di marzo 2024.
- Le illustrazioni, le mappe e le copertine sono ancora nel Drive
  (`Arcanastrum/`), non nel repo.

## 8. Prossimi passi

1. Confermare lo stato dei titoli segnati `da verificare` in `catalogo.yml`.
2. Definire il tema della linea sui PDF pubblicati (sezione 6).
3. Portare nel repo mappe e illustrazioni scelte (`impaginazione/arte/<id>/`)
   e le copertine digitali (`impaginazione/copertine/<id>.pdf`), poi
   collegarle nei file libro (`cover`, `plates`).
4. Completare i crediti delle illustrazioni nei file libro (oggi "da
   indicare").
5. Rivedere a mano i titoli più lunghi: tabelle larghe (Heroic Havoc,
   Bjornfell), blocchi da tenere insieme (`::: {.keep}`).
