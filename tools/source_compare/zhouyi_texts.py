"""Parsers for the two Chinese copies of the 周易 kept in ``sources/``.

``zhouyi.txt``           Project Gutenberg 25501, plain text.
``zhouyi-zhengyi.epub``  周易正義 from Chinese Wikisource, where the classic is
                         mixed with the notes of Wang Bi / Han Kangbo and the
                         subcommentary of Kong Yingda.

Both parsers return the classic only, split into the same sections, as strings
that contain nothing but Han characters. Punctuation is modern in both copies
and is not compared.

Standard library only: this is offline tooling and never ships in the app.
"""

from __future__ import annotations

import json
import re
import zipfile
from dataclasses import dataclass
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "sources"

WINGS = ("繫辭上", "繫辭下", "說卦", "序卦", "雜卦")

# Zhengyi EPUB: page number (the N of "OPS/cN_…") for every section.
ZHENGYI_PAGES: dict[str, range] = {str(n): range(n, n + 1) for n in range(1, 65)}
ZHENGYI_PAGES |= {
    "繫辭上": range(65, 77),
    "繫辭下": range(77, 86),
    "說卦": range(86, 97),
    "序卦": range(97, 98),
    "雜卦": range(98, 99),
}

_HAN = re.compile(r"[\u3007\u3400-\u9fff\uf900-\ufaff\U00020000-\U0003ffff]")


def han(text: str) -> str:
    """Keep Han characters only."""
    return "".join(_HAN.findall(text))


@dataclass(frozen=True)
class Segment:
    """A labelled stretch of the classic, e.g. ``line 3`` or ``small image 3``."""

    label: str
    text: str


# --------------------------------------------------------------------------
# Project Gutenberg copy
# --------------------------------------------------------------------------

_LINE = re.compile(r"^(初[九六]|[九六][二三四五]|上[九六]|用[九六])\s*：")
_LINE_NO = {"初": 1, "二": 2, "三": 3, "四": 4, "五": 5, "上": 6}


def _line_label(head: str) -> str:
    if head[0] == "用":
        return head
    return f"line {_LINE_NO[head[0]] if head[0] in _LINE_NO else _LINE_NO[head[1]]}"


def _gutenberg_body() -> str:
    raw = (SOURCES / "zhouyi.txt").read_text(encoding="utf-8-sig")
    start = raw.index("*** START OF")
    start = raw.index("\n", start)
    return raw[start : raw.index("*** END OF")]


def _parse_gutenberg_hexagram(body: str) -> list[Segment]:
    rows = [r.strip() for r in body.split("\n") if r.strip()]
    # The heading repeats the name on a row of its own. Hexagram 32 has none.
    if len(han(rows[0])) <= 2 and "：" not in rows[0]:
        rows = rows[1:]
    out: list[list[str]] = [["judgement", ""]]
    wenyan = False
    for row in rows:
        previous = out[-1][0]
        if row.startswith("文言曰"):
            wenyan = True
            out.append(["wenyan", ""])
        elif wenyan:
            pass
        elif row.startswith("彖曰"):
            out.append(["tuan", ""])
        elif row.startswith("象曰"):
            is_small = previous.startswith("line ") or previous.startswith("用")
            out.append(
                [f"small image of {previous}" if is_small else "image", ""]
            )
            # Hexagram 1 keeps the old layout: all lines first, then one 象傳.
            if is_small and not any(s[0] == "image" for s in out):
                out[-1][0] = "image and small images"
        elif match := _LINE.match(row):
            out.append([_line_label(match.group(1)), ""])
        out[-1][1] += row
    return [Segment(label, han(text)) for label, text in out if han(text)]


def gutenberg() -> dict[str, list[Segment]]:
    body = _gutenberg_body()
    parts = re.split(r"\n第[ 　一二三四五六七八九十]+卦[ 　]*\n", body)[1:]
    if len(parts) != 64:
        raise ValueError(f"expected 64 hexagrams, found {len(parts)}")
    wings_at = parts[63].index("《易經")
    parts[63], wings = parts[63][:wings_at], parts[63][wings_at:]
    out = {str(n): _parse_gutenberg_hexagram(p) for n, p in enumerate(parts, 1)}

    chapter = ""
    wing = ""
    texts: dict[str, list[list[str]]] = {name: [] for name in WINGS}
    for row in wings.split("\n"):
        head = re.match(r"^《易經.(.+?)傳》\s*(第.+章)?\s*$", row.strip())
        # 繫辭上傳 and 繫辭下傳 lose their 傳, the rest match WINGS directly.
        if head:
            wing = head.group(1)
            chapter = head.group(2) or ""
            continue
        if re.match(r"^第.+章$", row.strip()):
            chapter = row.strip()
            continue
        if not han(row):
            continue
        rows = texts[wing]
        if not rows or rows[-1][0] != chapter:
            rows.append([chapter, ""])
        rows[-1][1] += han(row)
    out |= {name: [Segment(c or name, t) for c, t in texts[name]] for name in WINGS}
    return out


# --------------------------------------------------------------------------
# 周易正義, Wikisource copy
# --------------------------------------------------------------------------

_VOID = {"br", "img", "meta", "link", "hr"}
_BLOCK = {"p", "dd", "section", "div", "li"}
_DROP = {"head", "table", "h1", "h2", "style", "title"}
NOTE_OPEN, NOTE_CLOSE = "\u27e8", "\u27e9"


class _Blocks(HTMLParser):
    """Turn a page into text blocks, with <small> notes fenced by ⟨ ⟩."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.blocks: list[str] = []
        self._buffer: list[str] = []
        self._stack: list[tuple[str, str]] = []
        self._dropping = 0

    def _flush(self) -> None:
        text = "".join(self._buffer).strip()
        if text:
            self.blocks.append(text)
        self._buffer = []

    def close(self) -> None:
        super().close()
        self._flush()

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
        if tag not in _VOID:
            self.handle_endtag(tag)

    def handle_starttag(self, tag, attrs):
        if tag in _VOID:
            if tag == "br":
                self._flush()
            return
        if tag in _BLOCK:
            self._flush()
        kind = ""
        if tag in _DROP:
            kind = "drop"
            self._dropping += 1
        elif tag == "small":
            kind = "note"
            self._buffer.append(NOTE_OPEN)
        self._stack.append((tag, kind))
        # Wikisource stores some characters (云, 卷) only in this attribute.
        variant = dict(attrs).get("data-mw-variant")
        if variant and not self._dropping:
            data = json.loads(variant)
            if "twoway" in data:
                self._buffer.append(data["twoway"][0]["t"])

    def handle_endtag(self, tag):
        while self._stack:
            open_tag, kind = self._stack.pop()
            if kind == "drop":
                self._dropping -= 1
            elif kind == "note":
                self._buffer.append(NOTE_CLOSE)
            if open_tag == tag:
                break
        if tag in _BLOCK:
            self._flush()

    def handle_data(self, data):
        if not self._dropping:
            self._buffer.append(data)


_SUBCOMMENTARY = re.compile(rf"^[{NOTE_OPEN}\s]*[【\[]+\s*疏")
_NOTE = re.compile(rf"{NOTE_OPEN}[^{NOTE_CLOSE}]*{NOTE_CLOSE}")
_TRIGRAMS = re.compile(rf"^\s*(.)下(.)上。?")
# Hexagram 1 only: the judgement itself was typeset as if it were a note.
_MISPLACED_JUDGEMENT = "乾：元、亨、利、貞。"


def zhengyi_blocks(section: str) -> list[str]:
    """All text blocks of a section, commentary included."""
    with zipfile.ZipFile(SOURCES / "zhouyi-zhengyi.epub") as book:
        pages = {
            int(m.group(1)): name
            for name in book.namelist()
            if (m := re.match(r"OPS/c(\d+)_.*\.xhtml$", name))
        }
        blocks: list[str] = []
        for page in ZHENGYI_PAGES[section]:
            parser = _Blocks()
            parser.feed(book.read(pages[page]).decode("utf-8"))
            parser.close()
            blocks += parser.blocks
    return blocks


@dataclass(frozen=True)
class ZhengyiSection:
    classic: str
    lower: str | None = None
    upper: str | None = None


def zhengyi() -> dict[str, ZhengyiSection]:
    out: dict[str, ZhengyiSection] = {}
    for section in ZHENGYI_PAGES:
        kept = []
        for block in zhengyi_blocks(section):
            if _SUBCOMMENTARY.match(block):
                continue
            if re.match(r"^周易\s*第.+卦$", block):
                continue
            block = _NOTE.sub(
                lambda m: m.group(0) if _MISPLACED_JUDGEMENT in m.group(0) else "",
                block,
            )
            kept.append(block)
        lower = upper = None
        if section.isdigit():
            head = _TRIGRAMS.match(kept[0])
            if not head:
                raise ValueError(f"hexagram {section}: no trigram heading")
            lower, upper = head.groups()
            kept[0] = kept[0][head.end() :]
        out[section] = ZhengyiSection(han("".join(kept)), lower, upper)
    return out
