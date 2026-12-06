# CLAUDE.md

Guida per Claude Code in questo repository.

Repo della linea **Heroic Havoc** (Ruolatori Solitari): sorgenti Markdown
in italiano del regolamento, dei supplementi, delle ambientazioni e dei
gazetteer, impaginati con md-typst-book. Leggi `PIPELINE.md` prima di
lavorarci: struttura, stati dei titoli, convenzioni del Markdown, comandi.

## Regole

- Lingua: italiano per testi, documentazione e messaggi di commit.
- I testi di lore restano interni al mondo: nessuna citazione di autori o
  opere reali nel corpo del testo, registro serio e non colloquiale.
- Il mondo si chiama **Threnavir** (anno 2857 Dopo la Frattura). Arcanastrum
  è il continente orientale, Vaeloth quello occidentale; Síantír è la
  penisola nordorientale di Vaeloth. Le Paludi Maledette sono a est di
  Arcanastrum, l'Arcipelago delle Ombre d'Argento a ovest. Dettagli in
  `mondo/threnavir.md`.
- Un titolo nuovo parte da un modello in `modelli/`, nasce in `bozze/` e si
  sposta in `testi/` (con `git mv`) quando passa in impaginazione; aggiorna
  `catalogo.yml` nello stesso commit.
- Testi esportati da Google Docs: `python3 strumenti/normalizza_gdocs.py FILE`.
- Dopo una modifica a un testo o a un file libro, compila il titolo
  (`md-typst-book build impaginazione/libri/<id>.yml`) e controlla che non
  ci siano errori.
