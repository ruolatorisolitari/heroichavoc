#!/usr/bin/env python3
"""Segnaposto per le illustrazioni di un titolo.

Legge impaginazione/arte/<id>/illustrazioni.yml e, per ogni voce il cui
file non esiste ancora, crea un PNG grigio delle misure giuste con nome,
formato, pixel e soggetto. Le illustrazioni vere (un file con lo stesso
nome) non vengono mai toccate: rieseguirlo non fa danni.

    python3 strumenti/segnaposto.py impaginazione/arte/siantir/illustrazioni.yml

Con --forza rigenera anche i segnaposto già presenti (solo quelli: un file
è un segnaposto se ha la marca "segnaposto" nei metadati del PNG).
"""
import argparse
import pathlib
import sys
import textwrap

import yaml
from PIL import Image, ImageDraw, ImageFont, PngImagePlugin

REPO = pathlib.Path(__file__).resolve().parent.parent
FONTS = REPO / "impaginazione" / "temi" / "havoc" / "fonts"

# Pixel di ogni formato (vedi illustrazioni.yml e PIPELINE.md).
FORMATI = {
    "banner": (1792, 1024),
    "vignetta": (1024, 1024),
    "tavola": (1536, 1536),
    "mappa": (1875, 2775),
}

GRIGIO = (226, 226, 226)
SCURO = (90, 90, 90)


def font(nome, size):
    return ImageFont.truetype(str(FONTS / nome), size)


def tratteggio(draw, box, passo=28, spessore=6, ellisse=False):
    x0, y0, x1, y1 = box
    if ellisse:
        import math
        cx, cy, r = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2
        n = int(2 * math.pi * r / passo)
        for i in range(0, n, 2):
            a0, a1 = 360 * i / n, 360 * (i + 1) / n
            draw.arc(box, a0, a1, fill=SCURO, width=spessore)
        return
    for x in range(x0, x1, passo * 2):
        draw.line([(x, y0), (min(x + passo, x1), y0)], fill=SCURO, width=spessore)
        draw.line([(x, y1), (min(x + passo, x1), y1)], fill=SCURO, width=spessore)
    for y in range(y0, y1, passo * 2):
        draw.line([(x0, y), (x0, min(y + passo, y1))], fill=SCURO, width=spessore)
        draw.line([(x1, y), (x1, min(y + passo, y1))], fill=SCURO, width=spessore)


def segnaposto(voce, dest):
    formato = voce["formato"]
    w, h = FORMATI[formato]
    tondo = formato == "vignetta"
    img = Image.new("RGB", (w, h), "white" if tondo else GRIGIO)
    d = ImageDraw.Draw(img)
    m = w // 24
    if tondo:
        d.ellipse([m, m, w - m, h - m], fill=GRIGIO)
        tratteggio(d, [m, m, w - m, h - m], ellisse=True)
    else:
        # la mappa va al vivo: il tratteggio segna il taglio (0,125 in = 38 px)
        b = 38 if formato == "mappa" else m
        tratteggio(d, [b, b, w - b, h - b])

    unit = w // 15 if tondo else w // 22
    righe = [
        (font("Alegreya-Black.ttf", int(unit * 1.25)), voce["file"]),
        (font("Alegreya-Bold.ttf", int(unit * 0.8)), f"{formato} · {w} × {h} px"),
    ]
    larghezza = 24 if tondo else (34 if formato != "mappa" else 30)
    for riga in textwrap.wrap(" ".join(str(voce.get("soggetto", "")).split()), larghezza):
        righe.append((font("Alegreya-Medium.ttf", int(unit * 0.7)), riga))
    alt = sum(f.getbbox(t)[3] - f.getbbox(t)[1] + unit // 3 for f, t in righe)
    y = (h - alt) // 2
    for i, (f, t) in enumerate(righe):
        bb = d.textbbox((0, 0), t, font=f)
        d.text(((w - (bb[2] - bb[0])) // 2, y - bb[1]), t, font=f, fill=SCURO)
        y += bb[3] - bb[1] + unit // 3 + (unit // 2 if i == 1 else 0)

    info = PngImagePlugin.PngInfo()
    info.add_text("segnaposto", voce["file"])
    img.save(dest, pnginfo=info)


def e_segnaposto(path):
    try:
        with Image.open(path) as im:
            return "segnaposto" in im.info
    except Exception:
        return False


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("elenco", type=pathlib.Path)
    ap.add_argument("--forza", action="store_true", help="rigenera i segnaposto già presenti")
    a = ap.parse_args()
    dati = yaml.safe_load(a.elenco.read_text(encoding="utf-8"))
    cartella = a.elenco.parent
    fatti, veri = 0, 0
    for voce in dati["illustrazioni"]:
        if voce["formato"] not in FORMATI:
            sys.exit(f"{voce['file']}: formato sconosciuto {voce['formato']!r}")
        dest = cartella / voce["file"]
        if dest.exists() and not (a.forza and e_segnaposto(dest)):
            veri += not e_segnaposto(dest)
            continue
        segnaposto(voce, dest)
        fatti += 1
    totale = len(dati["illustrazioni"])
    print(f"{fatti} segnaposto creati; {veri} illustrazioni vere su {totale}.")


if __name__ == "__main__":
    main()
