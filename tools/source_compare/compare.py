"""Compare the two Chinese copies character by character.

    python3 tools/source_compare/compare.py            # rewrite the report
    python3 tools/source_compare/compare.py --check    # fail if it is stale

Writes ``docs/source-comparison.md`` (the reading version) and
``docs/source-comparison.tsv`` (every single difference). Fails when a
difference is neither a known spelling variant, nor a reviewed note, nor an
entry of ``adjudications.json``, so nothing can be dropped in silence.
"""

from __future__ import annotations

import argparse
import difflib
import hashlib
import json
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path

import zhouyi_texts as texts

HERE = Path(__file__).resolve().parent
REPORT = texts.ROOT / "docs" / "source-comparison.md"
TABLE = texts.ROOT / "docs" / "source-comparison.tsv"

# An unmarked run this much longer than what it replaces is commentary whose
# brackets were lost. Every one was read; the digest below pins that reading.
NOTE_LENGTH = 5
CONTEXT = 6
SHOWN = ("judgement", "image", "line ", "用")


@dataclass
class Difference:
    section: str
    label: str
    before: str
    gutenberg: str
    zhengyi: str
    after: str
    kind: str = ""
    why: str = ""
    omen: bool = False

    @property
    def at(self) -> str:
        return f"{self.section}/{self.label}"

    @property
    def shown(self) -> bool:
        return self.section.isdigit() and self.label.startswith(SHOWN)


def _load(name: str):
    return json.loads((HERE / name).read_text(encoding="utf-8"))


def _alignment_map(variants) -> dict[str, str]:
    table = {c: group[0] for group in variants["graphic"] for c in group}
    for right, wrong, _ in variants["slips"]:
        table[wrong] = table.get(right, right)
    # 已, 己 and 巳 are confused throughout the Zhengyi transcription.
    table |= {"已": "已", "己": "已", "巳": "已"}
    return table


def _merge_transpositions(ops, a: str, b: str):
    """Join 'x inserted, y kept, x deleted' into one 'yx became xy'."""
    out = []
    for op in ops:
        if (
            op[0] != "equal"
            and len(out) >= 2
            and out[-1][0] == "equal"
            and out[-1][2] - out[-1][1] <= 2
            and out[-2][0] != "equal"
        ):
            first = out[-2]
            moved = (a[first[1] : first[2]], b[first[3] : first[4]])
            back = (b[op[3] : op[4]], a[op[1] : op[2]])
            near = first[4] - first[3] <= 2 and op[2] - op[1] <= 1
            if moved == back or (near and out[-1][2] - out[-1][1] == 2):
                out[-2:] = [("replace", first[1], op[2], first[3], op[4])]
                continue
        out.append(op)
    return out


def _label(segments, position: int) -> tuple[str, int]:
    for segment in segments:
        if position < len(segment.text):
            return segment.label, position
        position -= len(segment.text)
    return segments[-1].label, len(segments[-1].text)


def compare():
    """Return (differences, spelling counts, slip counts)."""
    variants = _load("variants.json")
    table = _alignment_map(variants)
    slips = {(r, w): why for r, w, why in variants["slips"]}
    entries = _load("adjudications.json")["entries"]
    known = {(e["at"], e["gutenberg"], e["zhengyi"]): e for e in entries}
    used = set()

    gutenberg, zhengyi = texts.gutenberg(), texts.zhengyi()
    differences: list[Difference] = []
    spelling: Counter[tuple[str, str]] = Counter()
    slipped: Counter[tuple[str, str]] = Counter()

    def judge(d: Difference) -> None:
        entry = known.get((d.at, d.gutenberg, d.zhengyi))
        if entry:
            used.add((d.at, d.gutenberg, d.zhengyi))
            d.kind, d.why = entry["verdict"], entry["why"]
            d.omen = entry.get("omen", False)
        elif len(d.zhengyi) - len(d.gutenberg) >= NOTE_LENGTH:
            d.kind = "note"
            d.why = "Commentary without its brackets."
        else:
            d.kind = "UNCLASSIFIED"
        differences.append(d)

    for section, segments in gutenberg.items():
        a = "".join(s.text for s in segments)
        b = zhengyi[section].classic
        norm = lambda s: "".join(table.get(c, c) for c in s)  # noqa: E731
        ops = difflib.SequenceMatcher(None, norm(a), norm(b), False).get_opcodes()
        for op, i, j, p, q in _merge_transpositions(ops, a, b):
            if op == "equal":
                for k in range(j - i):
                    x, y = a[i + k], b[p + k]
                    if x == y:
                        continue
                    if section == "49" and {x, y} == {"己", "巳"}:
                        at = i + k
                        judge(
                            Difference(
                                section, _label(segments, at)[0],
                                a[max(0, at - CONTEXT) : at], x, y,
                                a[at + 1 : at + 1 + CONTEXT],
                            )
                        )
                    elif (x, y) in slips:
                        slipped[x, y] += 1
                    else:
                        spelling[x, y] += 1
                continue
            judge(
                Difference(
                    section, _label(segments, i if j > i else max(0, i - 1))[0],
                    a[max(0, i - CONTEXT) : i], a[i:j], b[p:q], a[j : j + CONTEXT],
                )
            )
    stale = [k for k in known if k not in used]
    return differences, spelling, slipped, slips, stale


def notes_digest(differences) -> str:
    notes = [d for d in differences if d.why == "Commentary without its brackets."]
    text = "\n".join(f"{d.at}\t{d.gutenberg}\t{d.zhengyi}" for d in notes)
    return hashlib.sha256(text.encode()).hexdigest()


# --------------------------------------------------------------------------
# Report
# --------------------------------------------------------------------------

VERDICTS = {
    "zhengyi": "follow the Zhengyi",
    "gutenberg": "follow the Gutenberg copy",
    "open": "**open**",
    "either": "either",
    "heading": "heading only",
    "arrangement": "same text, other place",
    "note": "commentary, not the classic",
}


def _place(d: Difference) -> str:
    if d.section.isdigit():
        return f"{d.section}, {d.label}"
    return d.section if d.label == d.section else f"{d.section} {d.label}"


def _rows(differences) -> list[str]:
    out = [
        "| Place | Context | Gutenberg | Zhengyi | Proposal | Why |",
        "|---|---|---|---|---|---|",
    ]
    for d in differences:
        out.append(
            f"| {_place(d)} | {d.before}＿{d.after} | {d.gutenberg or '(none)'} "
            f"| {d.zhengyi or '(none)'} | {VERDICTS[d.kind]} | {d.why} |"
        )
    return out


def render(differences, spelling, slipped, slips) -> tuple[str, str]:
    real = [d for d in differences if d.kind not in ("note", "heading", "arrangement")]
    omens = [d for d in real if d.shown and d.omen]
    shown = [d for d in real if d.shown and not d.omen]
    rest = [d for d in real if not d.shown]
    formal = [d for d in differences if d.kind in ("heading", "arrangement")]
    notes = [d for d in differences if d.kind == "note"]
    total = sum(len(s.text) for v in texts.gutenberg().values() for s in v)
    kinds = Counter(d.kind for d in real)

    md = [
        "# Comparison of the two Chinese copies",
        "",
        "Generated by `tools/source_compare/compare.py`. Do not edit by hand: change",
        "`tools/source_compare/adjudications.json` and run the script again.",
        "",
        "- **Gutenberg**: `sources/zhouyi.txt`, the working copy, "
        f"{total:,} Chinese characters without punctuation.",
        "- **Zhengyi**: `sources/zhouyi-zhengyi.epub`, the 周易正義, with the notes and",
        "  the subcommentary removed.",
        "- **Third copy**: `zh.wikisource.org/wiki/周易/…`, used for doubts only. It was read",
        "  through a page reader and not downloaded. Of 28 pages tried 11 were found, so its",
        "  evidence is weaker than that of the two files.",
        "",
        "The *Proposal* column was written by Claude from the evidence quoted. No reader of",
        "classical Chinese has checked it. **It is a proposal for review, not a decision.**",
        "",
        "## Result",
        "",
        "**The Gutenberg copy cannot be used as it stands.** It has typing errors, and some",
        "of them change an omen. The text for the app should be the Gutenberg file corrected",
        "by the table below.",
        "",
        "| | Count |",
        "|---|---|",
        f"| Differences in text the app shows, touching an omen formula | {len(omens)} |",
        f"| Other differences in text the app shows | {len(shown)} |",
        f"| Differences in 彖, small images, 文言 and the other Wings | {len(rest)} |",
        f"| of all these, real textual questions left open | {kinds['open']} |",
        f"| Headings and rearranged passages | {len(formal)} |",
        f"| Commentary found inside the Zhengyi classic | {len(notes)} |",
        f"| Same word in another spelling | {sum(spelling.values()):,} |",
        f"| Slips of the Zhengyi transcription | {sum(slipped.values())} |",
        "",
        "Every difference, with its context, is in `docs/source-comparison.tsv`.",
        "",
        "## 1. Omen formulas",
        "",
        *_rows(omens),
        "",
        "## 2. Other text shown in the app",
        "",
        "Judgements, images (大象) and line statements.",
        "",
        *_rows(shown),
        "",
        "## 3. Text not shown in the app",
        "",
        *_rows(rest),
        "",
        "## 4. Headings and arrangement",
        "",
        *_rows(formal),
        "",
        "## 5. Commentary inside the Zhengyi classic",
        "",
        "The specification says that notes stand between 〈 〉 and commentary paragraphs begin",
        "with [疏]. **That is not always true in this file.** Han Kangbo's notes on most of",
        "繫辭 and part of 序卦 have no brackets at all, some of Wang Bi's notes lost theirs, and",
        "three passages of the classic were typeset as commentary (the judgement of hexagram",
        "1 and the small images of line 3 in hexagrams 8 and 18). Never extract the classic",
        "from this file by its marks alone.",
        "",
        f"The {len(notes)} unmarked passages are in the TSV with the kind `note`. In the",
        "hexagrams they are:",
        "",
        "| Place | After | Unmarked commentary |",
        "|---|---|---|",
        *(
            f"| {_place(d)} | {d.before} | {d.zhengyi[:40]}{'…' if len(d.zhengyi) > 40 else ''} |"
            for d in notes
            if d.section.isdigit()
        ),
        "",
        "## 6. Same word, other spelling",
        "",
        "Gutenberg form, Zhengyi form, number of places.",
        "",
        ", ".join(f"{x}/{y} {n}" for (x, y), n in spelling.most_common()) + ".",
        "",
        "Both copies write 無 almost everywhere, while the third copy writes 无. The specification lists the",
        "omens with 无 (无咎, 无悔, 无不利, 无攸利), so one form has to be chosen for the app",
        "before the omen table is built.",
        "",
        "## 7. Slips of the Zhengyi transcription",
        "",
        *(f"- {why}: {slipped[pair]}" for pair, why in slips.items() if slipped[pair]),
        "",
        "## 8. Canonical table (section 3.4 of the specification)",
        "",
        "Checked against the Zhengyi by `test_compare.py`: the lower and upper trigram that",
        "it states for each of the 64 hexagrams give the same lines as the table. The line",
        "names of the Gutenberg copy (初九, 六二…), which say whether each line is yang or",
        "yin, give the same result independently. The names agree except for spelling: 25",
        "(無妄 for 无妄) and 32 (恒 for 恆 in the Zhengyi).",
        "",
    ]
    tsv = ["section\tpart\tkind\tbefore\tgutenberg\tzhengyi\tafter\tshown_in_app\twhy"]
    for d in differences:
        tsv.append(
            "\t".join(
                [d.section, d.label, d.kind, d.before, d.gutenberg, d.zhengyi,
                 d.after, "yes" if d.shown else "no", d.why]
            )
        )
    for kind, counts in (("spelling", spelling), ("slip", slipped)):
        for (x, y), n in counts.most_common():
            tsv.append(f"(all)\t{n} places\t{kind}\t\t{x}\t{y}\t\t\t")
    return "\n".join(md), "\n".join(tsv) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    differences, spelling, slipped, slips, stale = compare()
    problems = [
        f"unclassified: {d.at} {d.before}[{d.gutenberg}|{d.zhengyi}]{d.after}"
        for d in differences
        if d.kind == "UNCLASSIFIED"
    ]
    problems += [f"adjudication never used: {key}" for key in stale]
    digest = notes_digest(differences)
    if digest != _load("adjudications.json")["reviewed_notes_sha256"]:
        problems.append(f"unmarked notes changed, read them again: {digest}")
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1

    report, table = render(differences, spelling, slipped, slips)
    if args.check:
        current = REPORT.read_text("utf-8"), TABLE.read_text("utf-8")
        if current != (report, table):
            print("docs/source-comparison.* is stale", file=sys.stderr)
            return 1
        return 0
    REPORT.write_text(report, encoding="utf-8")
    TABLE.write_text(table, encoding="utf-8")
    print(f"wrote {REPORT.relative_to(texts.ROOT)} and {TABLE.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
