#!/usr/bin/env python3
"""Normalizza un Markdown esportato da Google Docs per la pipeline.

Uso: python3 strumenti/normalizza_gdocs.py FILE.md [FILE.md ...]

Modifica i file sul posto. Non tocca il testo dei capitoli:

1. Il frontespizio (titolo, sottotitolo, versione, data, crediti, licenza:
   tutto ciò che sta prima del primo capitolo) diventa un blocco YAML in
   testa al file (`title` e `frontespizio`). Pandoc lo legge come metadati
   e non lo stampa (se dopo la licenza c'è testo, resta nel corpo): titolo, crediti e licenza del libro stampato vengono
   dal file libro in `impaginazione/libri/`.
2. Il sommario manuale (righe "Sommario" e voci con numero di pagina) è
   tolto: l'indice lo genera l'impaginazione.
3. I titoli vuoti (`# ` senza testo) sono i salti pagina di Google Docs:
   diventano `{{< pagebreak >}}` (quelli prima del primo capitolo sono
   tolti).
4. Il grassetto attorno a un titolo intero (`## **Titolo**`) è tolto.
5. Gli ancoraggi automatici di Google Docs in coda ai titoli
   (`{#titolo-del-capitolo}`) sono tolti: pandoc genera da sé gli id, e
   gli ancoraggi con apostrofi o puntini di sospensione finivano stampati.
6. Le immagini incorporate in base64 (`[image1]: <data:...>`) sono tolte;
   ogni loro richiamo (`![][image1]`) diventa un commento
   `<!-- illustrazione: image1 -->`, che segna dove andava l'immagine.

Rieseguirlo su un file già normalizzato non cambia nulla.
"""

import re
import sys
from pathlib import Path

EMPTY_HEADING = re.compile(r"^#{1,6}\s*$")
BOLD_HEADING = re.compile(r"^(#{1,6}) +\*\*(.+?)\*\*\s*$")
ANCHOR = re.compile(r"^(#{1,6} .*?)\s*\{#[^}]*\}\s*$")
TOC_ENTRY = re.compile(r"^\[(\*\*)?.*\t\s*\d+(\*\*)?\]\(#.*\)\s*$")
TOC_TITLE = re.compile(r"^(#\s+)?\**Sommario\**\s*$")
IMAGE_DEF = re.compile(r"^\[image\d+\]:\s*<data:")
IMAGE_REF = re.compile(r"!\[[^\]]*\]\[(image\d+)\]")
PAGEBREAK = "{{< pagebreak >}}"
CHAPTER = re.compile(r"^#\s+\S")
LICENSE = re.compile(r"^Quest.opera è stata rilasciata con licenza")


def yaml_quote(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def normalize(text: str) -> str:
    already = text.startswith("---\n")
    out = []
    for line in text.split("\n"):
        if IMAGE_DEF.match(line):
            continue
        if TOC_TITLE.match(line) or TOC_ENTRY.match(line):
            continue
        if EMPTY_HEADING.match(line):
            out.append(PAGEBREAK)
            continue
        m = ANCHOR.match(line)
        if m:
            line = m.group(1)
        m = BOLD_HEADING.match(line)
        if m:
            line = f"{m.group(1)} {m.group(2).strip()}"
        line = IMAGE_REF.sub(lambda m: f"<!-- illustrazione: {m.group(1)} -->", line)
        out.append(line)

    # frontespizio: dal primo "# " al secondo "# "
    chapters = [i for i, l in enumerate(out) if CHAPTER.match(l)]
    if len(chapters) >= 2 and not already:
        first, second = chapters[0], chapters[1]
        title = re.sub(r"\s*\{#[^}]*\}$", "", out[first][1:].strip()).replace("**", "")
        front = [l for l in out[first + 1:second] if l != PAGEBREAK]
        # il frontespizio finisce con la licenza: il testo che la segue
        # (un'introduzione senza titolo) resta nel corpo
        lic = [i for i, l in enumerate(front) if LICENSE.match(l)]
        rest = []
        if lic:
            rest = front[lic[-1] + 1:]
            front = front[:lic[-1] + 1]
        while front and not front[0].strip():
            front.pop(0)
        while front and not front[-1].strip():
            front.pop()
        header = ["---", f"title: {yaml_quote(title)}"]
        if front:
            header.append("frontespizio: |")
            header += [("  " + l) if l.strip() else "" for l in front]
        header += ["---", ""]
        rest = [l for l in rest if l != PAGEBREAK]
        out = [l for l in out[:first] if l != PAGEBREAK] + header + rest + out[second:]

    # salti pagina consecutivi -> uno; righe vuote multiple -> una
    text = "\n".join(out)
    text = re.sub(r"(\{\{< pagebreak >\}\}\n(\s*\n)*)+", PAGEBREAK + "\n\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text).strip("\n") + "\n"
    return text


def main(paths):
    for p in map(Path, paths):
        old = p.read_text(encoding="utf-8")
        new = normalize(old)
        if new != old:
            p.write_text(new, encoding="utf-8")
            print(f"normalizzato: {p}")
        else:
            print(f"invariato:    {p}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
