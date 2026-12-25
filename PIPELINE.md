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
  regolamento/            Heroic Havoc, Galactic Havoc, Atomic Havoc
  supplementi/            Sovereign Havoc, Battlefield Havoc, Marches Havoc
  ambientazioni/          Arcanastrum, Bjornfell, Síantír
  gazetteer/              Paludi Maledette, Foresta Incantata, Oasi di Nalshaghrik
bozze/                    supplementi nuovi in lavorazione
mondo/                    bibbia del mondo, non si impagina: Threnavir, proposte di espansione
modelli/                  modelli di capitolo: ambientazione, gazetteer, fazione, isola, città
impaginazione/
  libri/<id>.yml          file libro di md-typst-book, uno per titolo
  temi/havoc/             tema dei manuali e delle ambientazioni (theme.typ, theme.yml, filter.lua, fonts/)
  temi/havoc-gazetteer/   tema dei gazetteer (estende havoc)
  copertine/<id>.pdf      copertina dell'edizione digitale (una pagina, 6 x 9 in)
  arte/<id>/              illustrazioni e mappe usate come tavole
sito/                     vetrina e SRD con Quarto (vedi sito/README.md)
strumenti/                script di servizio (normalizza_gdocs.py, rifinisci.py, genera_srd.py)
catalogo.yml              stato redazionale dei titoli
.github/workflows/        compila.yml (controllo), rilascio-libro.yml (release), sito.yml (sito)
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
- Illustrazioni: `![](../../impaginazione/arte/<id>/file.png){.formato}`, da
  sole in un paragrafo. Il formato decide la composizione (sezione 6,
  "Illustrazioni"). Un'immagine senza formato resta com'è, adattata alla
  colonna; `{width=60% fig-alt="..."}` ne fissa la larghezza e la descrive a chi
  non la vede. L'SRD online usa gli stessi file: li copia `genera_srd.py`.
- Dove un'illustrazione dell'edizione originale manca, il segnaposto è
  `<!-- illustrazione: imageN -->`.
- Una riga vuota prima di ogni titolo `#`: senza, pandoc lo legge come testo
  del paragrafo sopra (in Síantír sei capitoli sparivano così).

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

Prima di consegnare un provino, compila con:

```sh
python3 strumenti/rifinisci.py impaginazione/libri/siantir.yml
```

Compila come `md-typst-book build` e in più cerca nel PDF i paragrafi
spezzati tra due pagine con meno di 3 righe da una delle due parti; li
segna in `impaginazione/libri/<id>.interi` (va nel commit) e ricompila
finché non ne resta nessuno. Dopo una modifica al testo, `--da-capo`
riparte da un elenco vuoto.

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

## 6. Veste grafica

Due temi in `impaginazione/temi/`, misurati sui PDF pubblicati (6 x 9 in):

| Tema | Per | Modello |
| --- | --- | --- |
| `havoc` | regolamento, supplementi, ambientazioni | Bjornfell 1.0, Heroic Havoc 1.6, Arcanastrum 1.0 |
| `havoc-gazetteer` | gazetteer | Le Paludi Maledette 1.0 (stessa veste di Foresta Incantata e Oasi di Nalshaghrik) |

Misure comuni (pt dal taglio della pagina):

| Elemento | Valore |
| --- | --- |
| Pagina | 6 x 9 in; margini laterali 46.3, inferiore 103; superiore 46.3 (manuali) o 93.7 (gazetteer) |
| Testo | Alegreya Medium 10, a bandiera, senza sillabazione; passo di riga 15.65, 27.7 tra due paragrafi |
| Capitolo (`#`) | Alegreya Black 16, pagina nuova; 31 tra la sua linea di base e quella del testo |
| Livello 2 (`##`) | 14 pt, Black nei manuali, ExtraBold nei gazetteer |
| Livello 3 (`###`) | Alegreya Bold 12 |
| Elenchi | pallino pieno a 18 dal margine, testo a 36 |
| Numero di pagina | Alegreya Bold 16 centrato, linea di base a 573.2 |
| Tabelle | larghe quanto la colonna, senza filetti; intestazione in grassetto, righe alterne #efefef; fino a 4 colonne 10 pt con righe ariose, oltre 9 pt con righe strette; fino a 16 righe non si spezzano |
| Bestiario | il capitolo `# Creature` su due colonne, fino al titolo `#` o `##` successivo |
| Frontespizio manuali | titolo Jolly Lodger 72, sottotitolo Almendra SC 22 (`subtitle`), "Heroic Havoc" Jolly Lodger 40 (`title_line: true`), versione, data, badge CC BY-SA |
| Frontespizio gazetteer | titolo Alegreya Black 26, `subtitle` ("Un gazetteer per") in Alegreya SemiBold 14 seguito da "Heroic Havoc" in Jolly Lodger 20, "versione - data", badge |
| Sommario | titolo come un capitolo, voci Alegreya Bold 10 ogni 16.6 con i puntini; sotto, crediti e licenza (`credits: contents`) |

Font, tutti OFL, in `temi/havoc/fonts/`: Alegreya (istanze statiche
ricavate dal font variabile di Google Fonts), Jolly Lodger, Almendra SC.

Opzioni da usare nel file libro (`options:`): `version`, `date` (sul
frontespizio), `title_line`, `title_lines` (titolo lungo su due righe, come
Síantír), `title_fit` (titolo e sottotitolo larghi uguali,
come Heroic Havoc 1.6), `chapter_break: false` quando i salti pagina sono
nel sorgente (testi venuti da Google Docs), `credits: none`,
`table_small_from` (da quante colonne le tabelle scendono a 8 pt). Le altre
misure sono in `theme.yml` con un commento ciascuna.

Convenzioni del Markdown che il tema riconosce (`temi/havoc/filter.lua`):

- `# Creature`: bestiario su due colonne. Per altri capitoli,
  `due_colonne: [Titolo, ...]` nel blocco YAML del sorgente.
- `::: {.due-colonne}` ... `:::`: un pezzo qualsiasi su due colonne.
- Dentro le due colonne `{{< pagebreak >}}` è un salto di colonna.
- L'allineamento delle colonne delle tabelle viene dal sorgente (`:---:`
  centrato, il resto a sinistra).

### Regole di impaginazione

Valgono per tutti i titoli, senza interventi a mano:

- Il sommario sta su una pagina sola con crediti e licenza: se le voci sono
  troppe si stringono, prima l'interlinea e poi il corpo.
- Niente righe isolate né pezzi di paragrafo di meno di 3 righe in fondo o
  in cima alla pagina (righe isolate: Typst; pezzi di due righe:
  `strumenti/rifinisci.py`).
- Una voce di elenco non si spezza mai; un elenco fino a 6 voci
  (`list_keep_items`), come la scheda di una creatura, sta tutto sulla
  stessa pagina.
- Bestiario su due colonne: 2 voci per colonna, 4 per pagina
  (`voci_per_colonna` nel blocco YAML del sorgente per cambiarlo).

### Illustrazioni

Le misure vengono da Bjornfell 1.0. Ogni formato è una classe
sull'immagine nel sorgente:

| Formato | Composizione | Pixel del file |
| --- | --- | --- |
| `.banner` | scena a tutta colonna, 339 x 194 pt (7:4), tra i paragrafi | 1792 x 1024 |
| `.vignetta` | tondo centrato da 185 pt (`vignetta_size`), sfondo bianco | 1024 x 1024 |
| `.tavola` | quadrato a tutta colonna su una pagina sua, col numero di pagina | 1536 x 1536 o più |
| `.mappa` | pagina intera al vivo, senza numero | 1875 x 2775 (6,25 x 9,25 in a 300 dpi) |

Le mappe al vivo toccano il margine interno: nell'edizione di stampa il
controllo dei margini KDP le segnala, ed è atteso (l'arte al vivo può
arrivare alla piega, il testo no). Le illustrazioni si aggiungono quando
il testo è impaginato e definitivo, nei vuoti che restano.

Un supplemento nuovo: `theme: havoc` con `subtitle` e `title_line: true`
(ambientazione), oppure `theme: havoc-gazetteer` con
`subtitle: "Un gazetteer per"`.

Non ancora riprodotti: le illustrazioni e le mappe dei titoli pubblicati (sono nel Drive), la pagina
con la mappa dopo il frontespizio dei gazetteer (si fa con `plates`), le
copertine (`cover`).

### Sul web

Il sito (`sito/`) riprende la stessa veste: Alegreya, Jolly Lodger per i
titoli di pagina, Almendra SC per i sottotitoli, tabelle a righe alterne
#efefef, bestiario su due colonne; in più il giallo del logo (#ffe600) su
nero. L'SRD non è un testo a parte: si genera dal
regolamento e dai supplementi, dalle ambientazioni e dai gazetteer del
catalogo che stanno in `testi/`, quindi una correzione a un testo aggiorna
libro e SRD insieme. I titoli in stato `bozza` restano fuori. Quando
un titolo esce dalla bozza, aggiungi la sua barra laterale in
`sito/_quarto.yml`. Se cambiano i capitoli del regolamento,
aggiorna `PAGINE` in `strumenti/genera_srd.py`. Istruzioni in
[sito/README.md](sito/README.md).

## 7. Stato (2026-12-06)

- Importati i sorgenti dei nove titoli, ripuliti dalle esportazioni di
  Google Docs (i titoli vuoti, che erano salti pagina, restano salti pagina).
- Veste grafica riprodotta (sezione 6). Tutti i titoli si compilano,
  edizione digitale e di stampa, senza avvisi sui margini KDP. Pagine
  dell'edizione digitale, senza illustrazioni, e tra parentesi quelle del
  PDF pubblicato con le illustrazioni: Heroic Havoc 83 (88), Sovereign
  Havoc 99, Marches Havoc 36, Arcanastrum 46 (77), Bjornfell 83 (89),
  Síantír 76, Paludi Maledette 59 (67), Foresta Incantata 40 (51), Oasi di
  Nalshaghrik 40 (41). Il testo di Bjornfell cade sulle stesse linee di
  base dell'originale.
- La Foresta Incantata viene dall'edizione 1.0 (cartella `markdown/` del
  Drive, dicembre 2024), più recente della bozza di marzo 2024.
- Síantír ha il primo provino con la veste di Bjornfell, senza illustrazioni.
- Atomic Havoc e Battlefield Havoc (2026-12-25) vengono dalle edizioni 1.0 del
  Drive; Battlefield ha le foto e le schermate degli esempi
  (`impaginazione/arte/battlefield-havoc/`).
- Le altre illustrazioni, le mappe e le copertine sono ancora nel Drive
  (`Arcanastrum/`), non nel repo.

## 8. Prossimi passi

1. Confermare lo stato dei titoli segnati `da verificare` in `catalogo.yml`.
2. Portare le illustrazioni e confrontare di nuovo i titoli con i PDF
   pubblicati pagina per pagina.
3. Portare nel repo mappe e illustrazioni scelte (`impaginazione/arte/<id>/`)
   e le copertine digitali (`impaginazione/copertine/<id>.pdf`), poi
   collegarle nei file libro (`cover`, `plates`).
4. Aggiungere ai crediti dei file libro le illustrazioni, quando entrano
   nel libro.
5. Rivedere a mano i titoli più lunghi: tabelle larghe (Heroic Havoc,
   Bjornfell), blocchi da tenere insieme (`::: {.keep}`).
