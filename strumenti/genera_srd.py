#!/usr/bin/env python3
"""Genera le pagine dell'SRD del sito dal sorgente del regolamento.

L'SRD non ha un testo suo: viene da testi/regolamento/heroic-havoc.md, lo
stesso file da cui si impagina il libro. Questo script lo divide in pagine
per il sito (una per gruppo di capitoli, vedi PAGINE) e scrive anche la
versione in pagina unica, da cui Quarto ricava EPUB, ODT e Markdown.

Quarto lo lancia da solo prima di compilare (`pre-render` in
sito/_quarto.yml). I file in sito/srd/ sono generati e fuori da git: non
modificarli a mano.
"""

import json
import pathlib
import re
import sys

RADICE = pathlib.Path(__file__).resolve().parent.parent
SORGENTE = RADICE / "testi/regolamento/heroic-havoc.md"
LIBRO = RADICE / "impaginazione/libri/heroic-havoc.yml"
USCITA = RADICE / "sito/srd"

# (file, titolo della pagina, capitoli `#` che contiene, nell'ordine del libro).
# Titolo None: la pagina prende il titolo del suo unico capitolo.
# L'elenco delle pagine nella barra laterale è in sito/_quarto.yml.
PAGINE = [
    ("index", "SRD di Heroic Havoc", ["Introduzione"]),
    ("eroe", "L'Eroe", ["Crea un Eroe", "Sei un…", "Attributi", "Competenze Specializzate"]),
    ("magia", None, ["Magia"]),
    ("combattimento", "Azioni e combattimento", [
        "Azioni", "Combattimento", "Fuga", "Combattimento Multiplo",
        "Utilizzare la FORTUNA nel Combattimento", "Guarigione"]),
    ("esperienza", None, ["Esperienza e Avanzamento"]),
    ("emporio", None, ["Emporio"]),
    ("avventurarsi", None, ["Avventurarsi"]),
    ("tesori", None, ["Tesori"]),
    ("creature", None, ["Creature"]),
    ("giocare-in-gruppo", None, ["Appendice A: Giocare in gruppo"]),
    ("domande-frequenti", None, ["Appendice B: Domande Frequenti"]),
    ("ecosistema", None, ["Appendice C: L’ecosistema aperto di Heroic Havoc"]),
    ("modifiche", None, ["Appendice D: Registro delle Modifiche"]),
    ("licenza", None, ["Licenza"]),
]

SCARICA = """
::: {.scarica}
[Leggi in pagina unica](completo.qmd){.btn .btn-havoc}
[PDF](heroic-havoc-srd.pdf){.btn .btn-havoc-vuoto}
[EPUB](completo.epub){.btn .btn-havoc-vuoto}
[ODT](completo.odt){.btn .btn-havoc-vuoto}
[Markdown](completo.md){.btn .btn-havoc-vuoto}
:::
"""

FORMATI = """format:
  html:
    toc-depth: 2
  epub:
    author: Ruolatori Solitari
    toc: true
    toc-depth: 2
  odt:
    author: Ruolatori Solitari
    toc: true
    toc-depth: 2
  gfm:
    toc: false
format-links:
  - text: PDF
    icon: file-pdf
    href: heroic-havoc-srd.pdf
  - epub
  - odt
  - gfm
search: false
"""


def pulisci(testo):
    """Toglie ciò che serve solo alla pagina stampata."""
    testo = re.sub(r"\A---\n.*?\n---\n", "", testo, flags=re.S)
    testo = re.sub(r"^\{\{< pagebreak >\}\}\n?", "", testo, flags=re.M)
    testo = re.sub(r"<!--.*?-->\n?", "", testo, flags=re.S)
    return re.sub(r"\n{3,}", "\n\n", testo).strip() + "\n"


def capitoli(testo):
    """Divide il testo ai titoli `#`: {titolo: corpo senza il titolo}."""
    pezzi = re.split(r"^# +(.+?) *$", testo, flags=re.M)
    if pezzi[0].strip():
        sys.exit("genera_srd: c'è testo prima del primo capitolo")
    trovati = {}
    for titolo, corpo in zip(pezzi[1::2], pezzi[2::2]):
        titolo = re.sub(r"\s+", " ", titolo)
        if titolo in trovati:
            sys.exit(f"genera_srd: capitolo doppio: {titolo}")
        trovati[titolo] = corpo.strip() + "\n"
    return trovati


def scendi(testo):
    """Abbassa di un livello tutti i titoli."""
    return re.sub(r"^(#{1,5}) ", r"#\1 ", testo, flags=re.M)


def bestiario(testo):
    """Mette le schede delle creature in due colonne (classe .bestiario)."""
    inizio = re.search(r"^### ", testo, re.M)
    fine = re.search(r"^## ", testo, re.M)
    if not inizio or not fine or inizio.start() > fine.start():
        sys.exit("genera_srd: il capitolo Creature non ha più le schede `###` prima dei `##`")
    a, b = inizio.start(), fine.start()
    return f"{testo[:a]}::: {{.bestiario}}\n\n{testo[a:b]}\n:::\n\n{testo[b:]}"


def pagina(nome, titolo, corpo, extra=""):
    testata = f"---\ntitle: {json.dumps(titolo, ensure_ascii=False)}\n{extra}---\n\n"
    file = USCITA / f"{nome}.qmd"
    contenuto = testata + corpo
    # Riscrivi solo se cambia, così `quarto preview` non riparte a vuoto.
    if not file.exists() or file.read_text(encoding="utf-8") != contenuto:
        file.write_text(contenuto, encoding="utf-8")


def main():
    testo = pulisci(SORGENTE.read_text(encoding="utf-8"))
    libro = capitoli(testo)

    previsti = [c for _, _, elenco in PAGINE for c in elenco]
    mancanti = [c for c in previsti if c not in libro]
    nuovi = [c for c in libro if c not in previsti]
    if mancanti or nuovi:
        sys.exit("genera_srd: i capitoli del regolamento sono cambiati, aggiorna PAGINE.\n"
                 f"  non trovati: {mancanti}\n  senza pagina: {nuovi}")

    versione = re.search(r'^  version: "?([^"\n]+)"?', LIBRO.read_text(encoding="utf-8"), re.M)
    if not versione:
        sys.exit(f"genera_srd: manca la versione in {LIBRO}")
    versione = versione.group(1)

    USCITA.mkdir(parents=True, exist_ok=True)
    for nome, titolo, elenco in PAGINE:
        if nome == "index":
            corpo = SCARICA + "\n" + libro[elenco[0]]
            pagina(nome, titolo, corpo, f'subtitle: "Versione {versione}"\n')
        elif titolo is None:
            corpo = libro[elenco[0]]
            pagina(nome, elenco[0], bestiario(corpo) if nome == "creature" else corpo)
        else:
            corpo = "\n".join(f"## {c}\n\n{scendi(libro[c])}" for c in elenco)
            pagina(nome, titolo, corpo)
    pagina("completo", f"Heroic Havoc SRD {versione}", testo,
           FORMATI)


if __name__ == "__main__":
    main()
