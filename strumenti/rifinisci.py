#!/usr/bin/env python3
"""Impagina un titolo e toglie i pezzi di paragrafo troppo corti.

Typst evita da solo le righe isolate (una riga in fondo o in cima alla
pagina), ma non i pezzi di due righe. Questo script compila il libro,
cerca nel PDF i paragrafi spezzati tra due pagine con meno di MIN righe da
una delle due parti, li segna in impaginazione/libri/<id>.interi e ricompila;
il tema (filter.lua) tiene interi i paragrafi segnati. Ripete finché non ne
resta nessuno. Il file .interi va nel commit, così la compilazione su
GitHub dà lo stesso risultato.

    python3 strumenti/rifinisci.py impaginazione/libri/siantir.yml

Dopo una modifica al testo conviene ripartire da zero: --da-capo svuota
il file prima di cominciare.
"""
import argparse
import pathlib
import re
import subprocess
import sys
import unicodedata

import pymupdf

MIN = 3
FINE_FRASE = ".:!?»)”"


def chiave(testo):
    """La stessa chiave che calcola filter.lua: le prime 40 lettere e cifre
    senza accenti, in minuscolo (le lettere accentate si saltano)."""
    testo = unicodedata.normalize("NFKC", testo)
    return re.sub(r"[^0-9a-z]", "", testo.lower())[:40]


def paragrafi(pagina):
    """Paragrafi del corpo di una pagina: righe raggruppate per distanza."""
    h = pagina.rect.height
    righe = []
    for b in pagina.get_text("dict")["blocks"]:
        if b["type"] != 0:
            continue
        for r in b["lines"]:
            t = "".join(s["text"] for s in r["spans"]).strip()
            if t and r["bbox"][3] < h - 80:   # fuori il numero di pagina
                righe.append((r["bbox"][1], r["bbox"][0], t))
    righe.sort()
    unite = []
    for y, x, t in righe:
        if unite and abs(unite[-1][0] - y) < 3:
            unite[-1][2] += " " + t
        else:
            unite.append([y, x, t])
    par = []
    for r in unite:
        if par and r[0] - par[-1][-1][0] < 20:   # passo di riga 15,65; tra paragrafi 27,7
            par[-1].append(r)
        else:
            par.append([r])
    return [[t for _, _, t in p] for p in par]


def spezzati(pdf):
    doc = pymupdf.open(pdf)
    trovati, prima = [], None
    for n, pagina in enumerate(doc, 1):
        par = paragrafi(pagina)
        if prima and par:
            coda, testa = prima, par[0]
            # una tabella spezzata ripete l'intestazione (d6, d66...): non è un paragrafo
            tabella = re.match(r"d\d+\b", testa[0])
            if coda[-1][-1:] not in FINE_FRASE and testa[0][:1].islower() and not tabella:
                if len(coda) < MIN or len(testa) < MIN:
                    trovati.append((n, len(coda), len(testa), coda[0]))
        prima = par[-1] if par else None
    return trovati


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("libro", type=pathlib.Path)
    ap.add_argument("--da-capo", action="store_true", help="svuota il file .interi prima di cominciare")
    a = ap.parse_args()
    interi = a.libro.with_suffix(".interi")
    pdf = a.libro.parent / "build" / (a.libro.stem + ".pdf")
    chiavi = [] if a.da_capo or not interi.exists() else interi.read_text(encoding="utf-8").split()
    for giro in range(1, 9):
        interi.write_text("".join(k + "\n" for k in chiavi), encoding="utf-8")
        subprocess.run(["md-typst-book", "build", str(a.libro)], check=True, stdout=subprocess.DEVNULL)
        nuovi = spezzati(pdf)
        for n, c, t, inizio in nuovi:
            print(f"giro {giro}, pagina {n}: {c} righe in fondo, {t} in cima: {inizio[:50]}...")
        nuove = [chiave(inizio) for *_, inizio in nuovi if chiave(inizio) not in chiavi]
        if not nuovi:
            print(f"{pdf}: nessun paragrafo spezzato male ({len(chiavi)} tenuti interi).")
            if not chiavi:
                interi.unlink()
            return
        if not nuove:
            sys.exit("restano paragrafi spezzati che non si possono tenere interi (più lunghi di una pagina?)")
        chiavi += nuove
    sys.exit("dopo 8 giri restano paragrafi spezzati male")


if __name__ == "__main__":
    main()
