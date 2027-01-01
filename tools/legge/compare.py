"""Compare Legge's text in the app with the scan of his book.

    python3 tools/legge/compare.py          # print where they differ
    python3 tools/legge/compare.py --write  # rewrite differences.json

``content/legge/en-GB.json`` is what Legge printed in 1882. It was made from two
automatic readings of the scan and, where they disagreed, from the page itself.
Here it is compared, word by word, with the reading that came with the book,
``sources/legge-1882-yi-king.epub``. Every difference is in ``differences.json``:
a fault of that reading, or the notes and headings of a page that the text
crosses. A test wants the list to be current, so no word can change by accident.

Standard library only: offline tooling that never ships in the app.
"""

from __future__ import annotations

import argparse
import difflib
import html
import json
import re
import sys
import unicodedata
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEXT = ROOT / "content" / "legge" / "en-GB.json"
SCAN = ROOT / "sources" / "legge-1882-yi-king.epub"
RECORD = Path(__file__).with_name("differences.json")

# The file of a page is this much further than the number printed on it.
OFFSET = 34


def units(hexagram: dict) -> dict[str, str]:
    """The passages of a hexagram, in the order of the book, the image apart."""
    found = {"judgement": hexagram["judgement"]}
    found |= {str(n): line for n, line in enumerate(hexagram["lines"], 1)}
    if "allLines" in hexagram:
        found["all"] = hexagram["allLines"]
    return found


def words(text: str) -> list[str]:
    """The words of [text] without accents, italics and punctuation."""
    plain = unicodedata.normalize("NFKD", text.replace("_", "").replace("Ʒ", "Z"))
    bare = "".join(c for c in plain if not unicodedata.combining(c))
    return re.findall(r"[A-Za-z]+", bare)


def pages(book: zipfile.ZipFile, first: int, last: int) -> list[str]:
    """The words of the printed pages [first] to [last], as the scan has them.

    The file of page 70 is broken: its words became the attributes of a tag, each
    only once. They are read from there, and the repeated ones are missing.
    """
    found = []
    for page in range(first, last + 1):
        file = book.read(f"EPUB/page_{page + OFFSET}.html").decode("utf-8")
        body = file[file.index("<body>"):].replace('=""', "")
        found += words(html.unescape(re.sub(r"</?(?:body|html|p)>", " ", body)))
    return found


def short(run: list[str]) -> str:
    """A run of words; of a long one, which is notes, only the ends."""
    if len(run) <= 12:
        return " ".join(run)
    return f"{' '.join(run[:3])} … {' '.join(run[-3:])} ({len(run)} words)"


def differences(passages: dict[str, str], scan: list[str]) -> dict[str, list]:
    """For each passage, pairs of what the scan has and what the app shows."""
    ours = [(at, word) for at, text in passages.items() for word in words(text)]
    found: dict[str, list] = {}
    match = difflib.SequenceMatcher(None, scan, [w for _, w in ours], False)
    for kind, a, b, c, d in match.get_opcodes():
        if kind == "equal" or c == 0 and d == 0 or c == len(ours):
            continue
        # Words of the scan between two passages are a number or a heading.
        if c == d and ours[c - 1][0] != ours[c][0]:
            continue
        at = ours[c][0]
        found.setdefault(at, []).append(
            [short(scan[a:b]), " ".join(word for _, word in ours[c:d])]
        )
    return found


def compare() -> dict[str, list]:
    hexagrams = json.loads(TEXT.read_text(encoding="utf-8"))["hexagrams"]
    found = {}
    with zipfile.ZipFile(SCAN) as book:
        for number, hexagram in hexagrams.items():
            following = hexagrams.get(str(int(number) + 1))
            for key, last, passages in (
                ("text", 210, units(hexagram)),
                ("image", 347, {"image": hexagram["image"]}),
            ):
                first = hexagram["pages"][key]
                end = following["pages"][key] if following else last
                here = differences(passages, pages(book, first, end))
                found |= {f"{number}.{at}": pairs for at, pairs in here.items()}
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
