"""Compare Wilhelm's text in the app with the scan of his book.

    python3 tools/wilhelm/compare.py          # print where they differ
    python3 tools/wilhelm/compare.py --write  # rewrite differences.json

``content/wilhelm/de-DE.json`` is what Wilhelm printed: the judgement, the image
and the lines of Book 1 of ``sources/wilhelm-1924-i-ging-1.pdf``, without his
commentary. It was made from two automatic readings of the scan and, where they
disagreed, from the page itself. Here it is compared, word by word, with the
reading that came with the PDF, its hidden layer of text. ``places.json`` says
where each printed line of it stands on its page, in points from the top left.
Every difference is in ``differences.json``, nearly all of them faults of that
reading. A test wants the list to be current, so no word can change by accident.

The label of a line ("Anfangs eine Neun bedeutet:") is left out here: a test
checks it against the figure of the hexagram instead.

Needs ``pdftotext``, of poppler-utils. Otherwise standard library only: offline
tooling that never ships in the app.
"""

from __future__ import annotations

import argparse
import difflib
import html
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEXT = ROOT / "content" / "wilhelm" / "de-DE.json"
SCAN = ROOT / "sources" / "wilhelm-1924-i-ging-1.pdf"
PLACES = Path(__file__).with_name("places.json")
RECORD = Path(__file__).with_name("differences.json")

# Book 1, the text with the commentary, is on these pages of the PDF.
FIRST, LAST = 23, 212

WORD = re.compile(
    r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">([^<]*)</word>'
)


def units(hexagram: dict) -> dict[str, str]:
    """The passages of a hexagram as printed, the labels of the lines apart."""
    found = {"judgement": hexagram["judgement"], "image": hexagram["image"]}
    for n, line in enumerate(hexagram["lines"], 1):
        found[str(n)] = line.split("\n", 1)[1]
    if "allLines" in hexagram:
        found["all"] = hexagram["allLines"].split("\n", 1)[1]
    return found


def words(text: str) -> list[str]:
    """The words of [text], without punctuation."""
    return re.findall(r"[^\W\d_]+", text)


def layer() -> dict[int, list[tuple[float, float, float, float, str]]]:
    """The words of the hidden text of each page of Book 1, with their boxes."""
    command = ["pdftotext", "-bbox", "-f", str(FIRST), "-l", str(LAST), str(SCAN), "-"]
    out = subprocess.run(command, capture_output=True, text=True, check=True).stdout
    found = {}
    for n, page in enumerate(out.split("<page ")[1:], FIRST):
        found[n] = [
            (float(a), float(b), float(c), float(d), html.unescape(w))
            for a, b, c, d, w in WORD.findall(page)
        ]
    return found


def read(page: list, box: list[float]) -> list[str]:
    """The words of the layer whose middle is in [box], from left to right."""
    x0, y0, x1, y1 = box
    inside = [
        w for w in page
        if y0 - 2 <= (w[1] + w[3]) / 2 <= y1 + 2 and x0 - 4 <= (w[0] + w[2]) / 2 <= x1 + 4
    ]
    return [word for w in sorted(inside) for word in words(w[4])]


def short(run: list[str]) -> str:
    return " ".join(run)


def differences(ours: str, scan: list[str]) -> list[list[str]]:
    """Pairs of what the layer has and what the app shows, where they differ."""
    shown = words(ours)
    found = []
    match = difflib.SequenceMatcher(None, scan, shown, False)
    for kind, a, b, c, d in match.get_opcodes():
        if kind != "equal":
            found.append([short(scan[a:b]), short(shown[c:d])])
    return found


def compare() -> dict[str, list]:
    hexagrams = json.loads(TEXT.read_text(encoding="utf-8"))["hexagrams"]
    places = json.loads(PLACES.read_text(encoding="utf-8"))
    pages = layer()
    found = {}
    for number, hexagram in hexagrams.items():
        for at, text in units(hexagram).items():
            scan = [w for page, *box in places[number][at] for w in read(pages[page], box)]
            if pairs := differences(text, scan):
                found[f"{number}.{at}"] = pairs
    return found


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--write", action="store_true")
    found = compare()
    if parser.parse_args().write:
        rows = ",\n".join(
            f"  {json.dumps(at)}: {json.dumps(pairs, ensure_ascii=False)}"
            for at, pairs in found.items()
        )
        RECORD.write_text(f"{{\n{rows}\n}}\n", encoding="utf-8")
    else:
        for at, pairs in found.items():
            for scan, shown in pairs:
                print(f"{at}: {scan!r} -> {shown!r}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
