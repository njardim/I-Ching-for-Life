"""Build ``content/classic.json``, the Chinese text the app shows.

    python3 tools/content/build_classic.py            # rewrite the file
    python3 tools/content/build_classic.py --check    # fail if it is stale

The text is the Gutenberg copy with the corrections of
``tools/source_compare/adjudications.json``, and nothing else. No Chinese of the
classic is typed here except the punctuation of the few places where a
correction changes how a sentence is cut (``PUNCTUATION``) or where the copy
cuts one against the reading we follow (``CUTS``), and the script checks that
those have the same characters.

Standard library only: offline tooling that never ships in the app.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "source_compare"))

import compare  # noqa: E402
import zhouyi_texts as texts  # noqa: E402

TARGET = ROOT / "content" / "classic.json"

# One spelling for each word. 无 is the form of the specification, 于 the one of
# the classic itself (於 belongs to its commentaries), 恆 the one of table 3.4.
SPELLING = str.maketrans({"無": "无", "於": "于", "恒": "恆"})

# Correction, and how it reads with punctuation.
PUNCTUATION = {("18/line 3", "之蠱小有悔"): "之蠱，小有悔"}

# Places where the punctuation of the copy, which is modern, cuts a sentence
# against the reading that the renderings follow (docs/divergences.md). The
# characters stay the same, and the script checks that they do.
CUTS = {
    ("3", "judgement"): ("貞，勿用，有攸往", "貞。勿用有攸往"),
    ("9", "line 6"): ("尚德載婦，貞厲", "尚德載，婦貞厲"),
    ("15", "line 3"): ("君子，有終吉", "君子，有終，吉"),
    ("19", "judgement"): ("元，亨，利，貞", "元亨利貞"),
    ("25", "judgement"): ("元，亨，利，貞", "元亨利貞"),
    ("41", "judgement"): ("利有攸往？曷之用，二簋可用享", "利有攸往。曷之用？二簋可用享"),
    ("59", "line 5"): ("渙王居，无咎", "渙，王居无咎"),
    ("63", "judgement"): ("亨，小利貞", "亨小，利貞"),
}

_LABEL = re.compile(r"^(?:初[九六]|[九六][二三四五]|上[九六]|用[九六])\s*：")


def punctuated() -> dict[str, dict[str, str]]:
    """The shown segments of the Gutenberg copy, with their punctuation."""
    parts = re.split(
        r"\n第[ 　一二三四五六七八九十]+卦[ 　]*\n", texts._gutenberg_body()
    )[1:]
    parts[63] = parts[63][: parts[63].index("《易經")]
    out: dict[str, dict[str, str]] = {}
    for number, part in enumerate(parts, 1):
        rows = [r.strip(" 　\r") for r in part.split("\n")]
        rows = [r for r in rows if r]
        if len(texts.han(rows[0])) <= 2 and "：" not in rows[0]:
            rows = rows[1:]
        found: dict[str, str] = {}
        label = "judgement"
        for row in rows:
            if row.startswith("文言曰"):
                break
            if row.startswith("彖曰"):
                label = "tuan"
            elif row.startswith("象曰"):
                label = "image" if "image" not in found else "small image"
            elif match := _LABEL.match(row):
                label = texts._line_label(match.group(0)[:2])
            elif label == "image" and number == 1:
                label = "small image"  # hexagram 1 lists them after the image
            found[label] = found.get(label, "") + row
        out[str(number)] = {
            k: v for k, v in found.items() if k not in ("tuan", "small image")
        }
    return out


def _replace(raw: str, before: str, old: str, after: str, new: str) -> str:
    """Replace the characters ``old`` between ``before`` and ``after``."""
    places = [i for i, c in enumerate(raw) if texts._HAN.match(c)]
    plain = "".join(raw[i] for i in places)
    wanted = before + old + after
    # The context can reach into the next segment: shorten it until it fits.
    options = [
        (before[i:], after[: len(after) - j])
        for i in range(len(before) + 1)
        for j in range(len(after) + 1)
    ]
    options.sort(key=lambda o: -len(o[0]) - len(o[1]))
    for left, right in options:
        if plain.count(left + old + right) == 1 and (left or right):
            start = plain.index(left + old + right) + len(left)
            if old:
                first, last = places[start], places[start + len(old) - 1] + 1
            else:
                first = last = places[start - 1] + 1
            return raw[:first] + new + raw[last:]
    raise ValueError(f"cannot place {wanted} in {plain}")


def build() -> dict[str, object]:
    segments = punctuated()
    plain = {
        (n, s.label): s.text
        for n, group in texts.gutenberg().items() if n.isdigit() for s in group
    }
    for n, group in segments.items():
        for label, raw in group.items():
            expected = plain[n, label]
            if n == "1" and label == "image":
                expected = expected[: len(texts.han(raw))]
            if texts.han(raw) != expected:
                raise ValueError(f"{n} {label}: {texts.han(raw)} != {expected}")

    applied = []
    differences, *_ = compare.compare()
    for d in differences:
        if not d.shown or d.kind in ("open", "gutenberg", "either", "note"):
            continue
        if d.kind == "heading":
            raw = segments[d.section]["judgement"]
            if not raw.startswith(d.gutenberg + "："):
                raise ValueError(f"{d.at}: no heading")
            segments[d.section]["judgement"] = raw[len(d.gutenberg) + 1 :].strip()
            continue
        if d.kind != "zhengyi":
            raise ValueError(f"{d.at}: unknown verdict {d.kind}")
        new = PUNCTUATION.get((d.at, d.zhengyi), d.zhengyi)
        if texts.han(new) != d.zhengyi:
            raise ValueError(f"{d.at}: punctuation changes the text")
        segments[d.section][d.label] = _replace(
            segments[d.section][d.label], d.before, d.gutenberg, d.after, new
        )
        applied.append(d.at)

    def clean(text: str) -> str:
        text = re.sub(r"^象曰：", "", _LABEL.sub("", text))
        return re.sub(r"[ 　]+", "", text).translate(SPELLING)

    def cut(n: str, label: str) -> str:
        text = clean(segments[n][label])
        if (n, label) not in CUTS:
            return text
        old, new = CUTS[n, label]
        if texts.han(old) != texts.han(new) or text.count(old) != 1:
            raise ValueError(f"{n} {label}: a cut that changes the text")
        return text.replace(old, new)

    hexagrams = {}
    for n, group in segments.items():
        entry: dict[str, object] = {
            "judgement": cut(n, "judgement"),
            "image": cut(n, "image"),
            "lines": [cut(n, f"line {k}") for k in range(1, 7)],
        }
        if all_lines := group.get("用九") or group.get("用六"):
            entry["allLines"] = clean(all_lines)
        hexagrams[n] = entry
    return {
        "_comment": "Generated by tools/content/build_classic.py. Do not edit.",
        "corrections": sorted(applied, key=lambda a: int(a.split("/")[0])),
        "hexagrams": hexagrams,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    text = json.dumps(build(), ensure_ascii=False, indent=1) + "\n"
    if args.check:
        if TARGET.read_text(encoding="utf-8") != text:
            print("content/classic.json is stale: run this script", file=sys.stderr)
            return 1
        return 0
    TARGET.parent.mkdir(exist_ok=True)
    TARGET.write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
