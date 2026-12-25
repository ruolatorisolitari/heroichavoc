#!/usr/bin/env python3
"""Genera le pagine dell'SRD del sito dai sorgenti dei libri.

L'SRD non ha testi suoi: viene dagli stessi file di testi/ da cui si
impaginano i libri. Questo script scrive:

- in sito/srd/ il regolamento, diviso in pagine (vedi PAGINE);
- in sito/srd/<id>/ ogni supplemento, ambientazione e gazetteer che
  catalogo.yml elenca con un sorgente in testi/, una pagina per capitolo,
  e così gli altri regolamenti; i titoli in stato `bozza` restano fuori;
- per ogni titolo la versione in pagina unica (completo.qmd per il
  regolamento, <id>/completo/<id>.qmd per gli altri), da cui Quarto ricava
  EPUB, ODT e Markdown.

Quarto lo lancia da solo prima di compilare (`pre-render` in
sito/_quarto.yml). I file in sito/srd/ sono generati e fuori da git: non
modificarli a mano. Con --pdf impagina invece i PDF da scaricare, con
md-typst-book. Serve PyYAML (arriva con md-typst-book).
"""

import json
import pathlib
import re
import shutil
import subprocess
import sys
import unicodedata

import yaml

RADICE = pathlib.Path(__file__).resolve().parent.parent
SORGENTE = RADICE / "testi/regolamento/heroic-havoc.md"
LIBRI = RADICE / "impaginazione/libri"
ARTE = RADICE / "impaginazione/arte"
CATALOGO = RADICE / "catalogo.yml"
QUARTO = RADICE / "sito/_quarto.yml"
USCITA = RADICE / "sito/srd"

# Tipi di titolo del catalogo che entrano nell'SRD oltre al regolamento,
# nell'ordine in cui compaiono: (tipo, intestazione, nome al singolare).
TIPI = [
    ("regolamento", "Altri regolamenti", "Regolamento"),
    ("supplemento", "Supplementi", "Supplemento"),
    ("ambientazione", "Ambientazioni", "Ambientazione"),
    ("gazetteer", "Gazetteer", "Gazetteer"),
]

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
::: {{.scarica}}
[Leggi in pagina unica]({completo}.qmd){{.btn .btn-havoc}}
[PDF]({pdf}){{.btn .btn-havoc-vuoto}}
[EPUB]({completo}.epub){{.btn .btn-havoc-vuoto}}
[ODT]({completo}.odt){{.btn .btn-havoc-vuoto}}
[Markdown]({completo}.md){{.btn .btn-havoc-vuoto}}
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
    href: {pdf}
  - epub
  - odt
  - gfm
search: false
"""

# File scritti in questo giro: gli altri .qmd e le altre immagini in USCITA
# sono avanzi.
scritti = set()


def pulisci(testo):
    """Toglie ciò che serve solo alla pagina stampata."""
    testo = re.sub(r"\A---\n.*?\n---\n", "", testo, flags=re.S)
    testo = re.sub(r"^\{\{< pagebreak >\}\}\n?", "", testo, flags=re.M)
    # Un'illustrazione può stare da sola in un titolo o in un grassetto.
    testo = re.sub(r"^(#+ |\*\*)<!--[^\n]*?-->(\*\*)? *\n", "", testo, flags=re.M)
    testo = re.sub(r"<!--.*?-->\n?", "", testo, flags=re.S)
    # Per pandoc «(CC) 2024» apre un elenco numerato: CC è 200 in romano.
    testo = re.sub(r"^\(CC\)", r"\\(CC)", testo, flags=re.M)
    return re.sub(r"\n{3,}", "\n\n", testo).strip() + "\n"


def dividi(testo):
    """Divide il testo ai titoli `#`: (testo iniziale, {titolo: corpo})."""
    pezzi = re.split(r"^# +(.+?) *$", testo, flags=re.M)
    trovati = {}
    for titolo, corpo in zip(pezzi[1::2], pezzi[2::2]):
        titolo = re.sub(r"\s+", " ", titolo)
        if titolo in trovati:
            sys.exit(f"genera_srd: capitolo doppio: {titolo}")
        trovati[titolo] = corpo.strip() + "\n"
    return pezzi[0].strip(), trovati


def scendi(testo):
    """Abbassa di un livello tutti i titoli."""
    return re.sub(r"^(#{1,5}) ", r"#\1 ", testo, flags=re.M)


def immagini(testo, ident):
    """Copia in sito/srd/<id>/immagini/ le immagini di impaginazione/arte/.

    Restituisce il testo con i percorsi relativi alle pagine dei capitoli.
    """
    def sposta(trovata):
        file = ARTE / trovata[1]
        if not file.is_file():
            sys.exit(f"genera_srd: in {ident} manca l'immagine {file.relative_to(RADICE)}")
        copia = USCITA / ident / "immagini" / file.name
        if copia in scritti and copia.read_bytes() != file.read_bytes():
            sys.exit(f"genera_srd: in {ident} due immagini si chiamano {file.name}")
        copia.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(file, copia)
        scritti.add(copia)
        return f"](immagini/{file.name})"

    return re.sub(r"\]\(\.\./\.\./impaginazione/arte/([^)\s]+)\)", sposta, testo)


def bestiario(testo):
    """Mette le schede `###` delle creature in due colonne (.bestiario).

    Le schede arrivano fino al primo `##`, o alla fine del capitolo. None se
    il capitolo non ha schede.
    """
    inizio = re.search(r"^### ", testo, re.M)
    if not inizio:
        return None
    fine = re.search(r"^## ", testo, re.M)
    a, b = inizio.start(), fine.start() if fine else len(testo)
    if a > b or "ABILITÀ" not in testo[a:b]:
        return None
    return f"{testo[:a]}::: {{.bestiario}}\n\n{testo[a:b]}\n:::\n\n{testo[b:]}"


def pagina(nome, titolo, corpo, barra, extra=""):
    testata = (f"---\ntitle: {json.dumps(titolo, ensure_ascii=False)}\n"
               f"sidebar: {barra}\n{extra}---\n\n")
    file = USCITA / f"{nome}.qmd"
    file.parent.mkdir(parents=True, exist_ok=True)
    scritti.add(file)
    contenuto = testata + corpo
    # Riscrivi solo se cambia, così `quarto preview` non riparte a vuoto.
    if not file.exists() or file.read_text(encoding="utf-8") != contenuto:
        file.write_text(contenuto, encoding="utf-8")


def libro_di(id_libro):
    """Il file libro di md-typst-book, da cui vengono versione e crediti."""
    libro = yaml.safe_load((LIBRI / f"{id_libro}.yml").read_text(encoding="utf-8"))
    if not libro.get("options", {}).get("version"):
        sys.exit(f"genera_srd: manca la versione in {id_libro}.yml")
    return libro


def titoli_srd():
    """I titoli del catalogo che entrano nell'SRD oltre al regolamento."""
    catalogo = yaml.safe_load(CATALOGO.read_text(encoding="utf-8"))["titoli"]
    return [t for tipo, _, _ in TIPI for t in catalogo
            if t["tipo"] == tipo and t["id"] != "heroic-havoc"
            and t["stato"] != "bozza" and t.get("libro")
            and (t.get("sorgente") or "").startswith("testi/")]


def nome_pagina(titolo):
    """Nome del file, senza accenti: «Dúnbrigh, la Città» -> dunbrigh-la-citta."""
    piano = unicodedata.normalize("NFKD", titolo.replace("’", "'"))
    piano = "".join(c for c in piano if not unicodedata.combining(c)).lower()
    return re.sub(r"[^a-z0-9]+", "-", piano).strip("-")


def elenco_titoli(titoli):
    """L'elenco degli altri titoli per la prima pagina dell'SRD."""
    righe = []
    for tipo, intestazione, _ in TIPI:
        voci = [f"[{t['titolo']}]({t['id']}/index.qmd)"
                for t in titoli if t["tipo"] == tipo]
        if voci:
            righe.append(f"**{intestazione}:** " + ", ".join(voci))
    return "::: {.altri-titoli}\n" + "\n\n".join(righe) + "\n:::\n"


def regolamento(titoli):
    testo = pulisci(SORGENTE.read_text(encoding="utf-8"))
    iniziale, libro = dividi(testo)
    if iniziale:
        sys.exit("genera_srd: c'è testo prima del primo capitolo del regolamento")

    previsti = [c for _, _, elenco in PAGINE for c in elenco]
    mancanti = [c for c in previsti if c not in libro]
    nuovi = [c for c in libro if c not in previsti]
    if mancanti or nuovi:
        sys.exit("genera_srd: i capitoli del regolamento sono cambiati, aggiorna PAGINE.\n"
                 f"  non trovati: {mancanti}\n  senza pagina: {nuovi}")

    versione = libro_di("heroic-havoc")["options"]["version"]
    for nome, titolo, elenco in PAGINE:
        if nome == "index":
            corpo = (SCARICA.format(completo="completo", pdf="heroic-havoc-srd.pdf") + "\n" + elenco_titoli(titoli)
                     + "\n" + libro[elenco[0]])
            pagina(nome, titolo, corpo, "srd", f'subtitle: "Versione {versione}"\n')
        elif titolo is None:
            corpo = libro[elenco[0]]
            if nome == "creature":
                corpo = bestiario(corpo) or sys.exit(
                    "genera_srd: il capitolo Creature non ha più le schede `###` prima dei `##`")
            pagina(nome, elenco[0], corpo, "srd")
        else:
            corpo = "\n".join(f"## {c}\n\n{scendi(libro[c])}" for c in elenco)
            pagina(nome, titolo, corpo, "srd")
    pagina("completo", f"Heroic Havoc SRD {versione}", testo, "srd",
           FORMATI.format(pdf="heroic-havoc-srd.pdf"))


def altro_titolo(titolo):
    """Le pagine di un supplemento, di un'ambientazione o di un gazetteer."""
    ident = titolo["id"]
    libro = libro_di(titolo["libro"])
    testo = pulisci((RADICE / titolo["sorgente"]).read_text(encoding="utf-8"))
    # L'invito al gruppo che chiude i libri: sul sito è già nel piè di pagina.
    testo = re.sub(r"^Cerchi altri appassionati con cui confrontarti\?.*\Z", "", testo,
                   flags=re.M | re.S).strip() + "\n"
    testo = immagini(testo, ident)
    iniziale, capitoli = dividi(testo)

    singolare = next(nome for tipo, _, nome in TIPI if tipo == titolo["tipo"])
    versione = libro["options"]["version"]

    # La prima pagina apre con il testo iniziale o, se manca, il primo capitolo.
    nomi = list(capitoli)
    apertura = iniziale
    if not apertura:
        primo = nomi.pop(0)
        apertura = capitoli[primo]
        if primo != "Introduzione":
            apertura = f"## {primo}\n\n{scendi(apertura)}"
    colophon = "\n\n".join(libro[c].strip() for c in ("credits", "license") if libro.get(c))
    corpo = (f"{SCARICA.format(completo=f'completo/{ident}', pdf=f'completo/{ident}.pdf')}\n{apertura}\n\n"
             f"::: {{.colophon}}\n{colophon}\n:::\n")
    pagina(f"{ident}/index", titolo["titolo"], corpo, ident,
           f'subtitle: "{singolare}, versione {versione}"\norder: 1\n')

    file = {}
    for ordine, nome in enumerate(nomi, 2):
        slug = nome_pagina(nome)
        if slug in file or slug == "index":
            sys.exit(f"genera_srd: in {ident} due pagine si chiamano {slug}")
        file[slug] = nome
        pagina(f"{ident}/{slug}", nome, bestiario(capitoli[nome]) or capitoli[nome], ident,
               f"order: {ordine}\n")
    # In una cartella sua, così la barra laterale non la conta tra i capitoli.
    pagina(f"{ident}/completo/{ident}", f"{titolo['titolo']} {versione}",
           testo.replace("](immagini/", "](../immagini/"), ident,
           FORMATI.format(pdf=f"{ident}.pdf"))


def controlla_barre(titoli):
    """Ogni titolo deve avere la sua barra laterale in _quarto.yml."""
    sito = yaml.safe_load(QUARTO.read_text(encoding="utf-8"))["website"]
    barre = {b["id"] for b in sito["sidebar"]}
    senza = [t["id"] for t in titoli if t["id"] not in barre]
    if senza:
        sys.exit(f"genera_srd: in sito/_quarto.yml manca la barra laterale (sidebar) di {senza}")


def impagina_pdf(titoli):
    pdf = [("heroic-havoc", USCITA / "heroic-havoc-srd.pdf")]
    pdf += [(t["libro"], USCITA / t["id"] / "completo" / f"{t['id']}.pdf") for t in titoli]
    for libro, uscita in pdf:
        uscita.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["md-typst-book", "build", str(LIBRI / f"{libro}.yml"),
                        "-o", str(uscita)], check=True)


def main():
    titoli = titoli_srd()
    if "--pdf" in sys.argv[1:]:
        impagina_pdf(titoli)
        return
    controlla_barre(titoli)
    regolamento(titoli)
    for titolo in titoli:
        altro_titolo(titolo)
    for file in [*USCITA.rglob("*.qmd"), *USCITA.glob("*/immagini/*")]:
        if file not in scritti:
            file.unlink()


if __name__ == "__main__":
    main()
