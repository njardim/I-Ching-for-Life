"""Checks on the source texts and on the comparison report.

    python3 -m unittest discover -s tools/source_compare
"""

import hashlib
import re
import unittest

import compare
import zhouyi_texts as texts

TRIGRAMS = {
    "乾": "111", "兌": "110", "離": "101", "震": "100",
    "巽": "011", "坎": "010", "艮": "001", "坤": "000",
}


def canonical_table():
    """The King Wen table, read from section 3.4 of the specification."""
    spec = (texts.ROOT / "docs" / "SPEC.md").read_text(encoding="utf-8")
    rows = re.findall(r"(\d+):([^\s:|]+):([^:|]+):([01]{6})", spec)
    return {int(n): (name, pinyin, lines) for n, name, pinyin, lines in rows}


class Sources(unittest.TestCase):
    def test_files_match_the_recorded_checksums(self):
        listed = {}
        for row in (texts.SOURCES / "SHA256SUMS").read_text().splitlines():
            digest, name = row.split()
            listed[name] = digest
        present = {
            p.name for p in texts.SOURCES.iterdir()
            if p.name not in ("README.md", "SHA256SUMS")
        }
        self.assertEqual(set(listed), present)
        for name, digest in listed.items():
            data = (texts.SOURCES / name).read_bytes()
            self.assertEqual(hashlib.sha256(data).hexdigest(), digest, name)


class CanonicalTable(unittest.TestCase):
    def setUp(self):
        self.table = canonical_table()
        self.zhengyi = texts.zhengyi()
        self.gutenberg = texts.gutenberg()

    def test_has_64_different_hexagrams(self):
        self.assertEqual(sorted(self.table), list(range(1, 65)))
        self.assertEqual(len({row[2] for row in self.table.values()}), 64)

    def test_lines_agree_with_the_trigrams_named_in_the_zhengyi(self):
        for number, (_, _, lines) in self.table.items():
            section = self.zhengyi[str(number)]
            with self.subTest(hexagram=number):
                self.assertEqual(
                    TRIGRAMS[section.lower] + TRIGRAMS[section.upper], lines
                )

    def test_line_names_agree_with_the_lines(self):
        """初九 / 初六 and so on in the text say whether a line is yang."""
        body = texts._gutenberg_body()
        parts = re.split(r"\n第[ 　一二三四五六七八九十]+卦[ 　]*\n", body)[1:]
        for number, part in enumerate(parts, 1):
            found = {}
            for row in part.split("《易經")[0].split("\n"):
                match = re.match(r"(初|上)([九六])：|([九六])([二三四五])：", row)
                if match:
                    position = match.group(1) or match.group(4)
                    value = match.group(2) or match.group(3)
                    found.setdefault("初二三四五上".index(position), value)
            lines = "".join("1" if found[i] == "九" else "0" for i in range(6))
            with self.subTest(hexagram=number):
                self.assertEqual(lines, self.table[number][2])

    def test_names_agree_with_both_copies(self):
        spelling = str.maketrans({"无": "無", "恒": "恆"})
        for number, (name, _, _) in self.table.items():
            for copy, judgement in (
                ("gutenberg", self.gutenberg[str(number)][0].text),
                ("zhengyi", self.zhengyi[str(number)].classic),
            ):
                start = judgement.translate(spelling)[:4]
                with self.subTest(hexagram=number, copy=copy):
                    self.assertIn(name.translate(spelling), start)


class Structure(unittest.TestCase):
    def test_every_hexagram_has_all_its_parts(self):
        for number in range(1, 65):
            labels = [s.label for s in texts.gutenberg()[str(number)]]
            with self.subTest(hexagram=number):
                self.assertEqual(labels[0], "judgement")
                self.assertIn("image", labels)
                self.assertIn("tuan", labels)
                self.assertEqual(
                    [x for x in labels if x.startswith("line ")],
                    [f"line {i}" for i in range(1, 7)],
                )
        self.assertIn("用九", [s.label for s in texts.gutenberg()["1"]])
        self.assertIn("用六", [s.label for s in texts.gutenberg()["2"]])


class Report(unittest.TestCase):
    def test_every_difference_is_explained_and_none_is_stale(self):
        differences, _, _, _, stale = compare.compare()
        self.assertEqual([d.at for d in differences if d.kind == "UNCLASSIFIED"], [])
        self.assertEqual(stale, [])

    def test_unmarked_notes_are_the_ones_that_were_read(self):
        differences = compare.compare()[0]
        self.assertEqual(
            compare.notes_digest(differences),
            compare._load("adjudications.json")["reviewed_notes_sha256"],
        )

    def test_report_is_up_to_date(self):
        differences, spelling, slipped, slips, _ = compare.compare()
        report, table = compare.render(differences, spelling, slipped, slips)
        self.assertEqual(compare.REPORT.read_text("utf-8"), report)
        self.assertEqual(compare.TABLE.read_text("utf-8"), table)


if __name__ == "__main__":
    unittest.main()
