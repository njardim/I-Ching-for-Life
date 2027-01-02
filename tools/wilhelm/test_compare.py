"""Checks that the text of Wilhelm in the app is the one of his book.

    python3 -m unittest discover -s tools/wilhelm
"""

import json
import re
import subprocess
import unittest

import compare

# How Wilhelm names the place of each line, with {} for Neun or Sechs.
LABELS = (
    "Anfangs eine {} bedeutet:",
    "{} auf zweitem Platz bedeutet:",
    "{} auf drittem Platz bedeutet:",
    "{} auf viertem Platz bedeutet:",
    "{} auf fünftem Platz bedeutet:",
    "Oben eine {} bedeutet:",
)

# How the images call the two trigrams, by their lines from the bottom.
TRIGRAMS = {
    "111": "Himmel",
    "110": "See",
    "101": "Feuer|Flamme|Licht|Blitz|Klarheit|Helle|Sonne",
    "100": "Donner",
    "011": "Wind|Holz|Baum|Bäume",
    "010": "Wasser|Wolken|Regen|Quell",
    "001": "Berg",
    "000": "Erde",
}

# The same trigrams in the file of the texts.
NAMES = {
    "111": "heaven",
    "110": "lake",
    "101": "fire",
    "100": "thunder",
    "011": "wind",
    "010": "water",
    "001": "mountain",
    "000": "earth",
}

# The names of the hexagrams in Chinese, as he spells them, stand together in
# the table of contents, on these pages of the PDF.
CONTENTS = (305, 306)

# What the hidden text of those pages has for a name that it reads wrongly.
# Each was looked at on the page.
MISREAD = {
    "1": "KlAN", "5": "Sü", "7": "SCHI", "9": "smu TSCHU", "10": "Lü",
    "11": "T.HI", "14": "D.H YU", "15": "KlAN", "16": "Yü", "17": "sm",
    "20": "GU.HN", "21": "SCHI HO", "25": "WU W.HNG", "26": "D.H TSCHU",
    "28": "DR GO", "29": "KM", "31": "HIAN", "34": "DR DSCHURNG",
    "37": "Gm JEN", "38": "Kur", "39": "GIAN", "40": "HIA", "43": "GURI",
    "53": "DSIAN", "59": "HURN", "60": "DSIA", "62": "smu GO",
}


class WilhelmTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        file = json.loads(compare.TEXT.read_text(encoding="utf-8"))
        cls.hexagrams = file["hexagrams"]
        cls.trigrams = file["trigrams"]
        spec = (compare.ROOT / "docs" / "SPEC.md").read_text(encoding="utf-8")
        cls.figures = dict(re.findall(r"(\d+):[^\s:|]+:[^:|]+:([01]{6})", spec))

    def test_every_difference_from_the_scan_is_recorded(self):
        recorded = json.loads(compare.RECORD.read_text(encoding="utf-8"))
        self.assertEqual(recorded, compare.compare())

    def test_all_the_64_in_order(self):
        self.assertEqual(list(self.hexagrams), [str(n) for n in range(1, 65)])
        pages = [h["page"] for h in self.hexagrams.values()]
        self.assertEqual(pages, sorted(pages))
        places = json.loads(compare.PLACES.read_text(encoding="utf-8"))
        for number, hexagram in self.hexagrams.items():
            with self.subTest(number):
                self.assertEqual(list(places[number]), list(compare.units(hexagram)))

    def test_each_line_is_in_its_place_and_of_its_kind(self):
        for number, hexagram in self.hexagrams.items():
            figure = self.figures[number]
            for n, line in enumerate(hexagram["lines"]):
                with self.subTest(f"{number}.{n + 1}"):
                    kind = "Neun" if figure[n] == "1" else "Sechs"
                    self.assertEqual(line.split("\n")[0], LABELS[n].format(kind))
            if figure in ("111111", "000000"):
                kind = "Neunen" if figure == "111111" else "Sechsen"
                label = f"Wenn lauter {kind} erscheinen, bedeutet das:"
                self.assertEqual(hexagram["allLines"].split("\n")[0], label)
            else:
                self.assertNotIn("allLines", hexagram)

    def test_each_image_names_the_trigrams(self):
        for number, hexagram in self.hexagrams.items():
            figure = self.figures[number]
            for trigram in (figure[:3], figure[3:]):
                with self.subTest(number):
                    self.assertRegex(hexagram["image"], TRIGRAMS[trigram])

    def test_the_table_of_the_trigrams(self):
        # It is in the introduction, and was copied from the page.
        self.assertEqual(set(self.trigrams), set(NAMES.values()))
        for figure, name in NAMES.items():
            with self.subTest(name):
                trigram = self.trigrams[name]
                self.assertEqual(trigram["page"], "V")
                self.assertRegex(trigram["image"], TRIGRAMS[figure])

    def test_the_chinese_names_are_those_of_the_table_of_contents(self):
        first, last = map(str, CONTENTS)
        command = ["pdftotext", "-layout", "-f", first, "-l", last, str(compare.SCAN), "-"]
        table = subprocess.run(command, capture_output=True, text=True, check=True).stdout
        german = r"(?:D[aei][res]|Nach|Vor|Innere|Gemeinschaft) "
        names = re.findall(rf"^ *\d+\.? (.+?) ?[I/(f] ?(?={german})", table, re.M)
        self.assertEqual(len(names), 64)
        found = {}
        for (number, hexagram), name in zip(self.hexagrams.items(), names):
            if name != hexagram["spelling"].upper():
                found[number] = name
        self.assertEqual(found, MISREAD)

    def test_a_trigram_is_spelt_as_the_hexagram_of_it_twice(self):
        for figure, name in NAMES.items():
            number = next(n for n, f in self.figures.items() if f == figure * 2)
            with self.subTest(name):
                spelling = self.hexagrams[number]["spelling"]
                self.assertEqual(self.trigrams[name]["spelling"], spelling)

    def test_only_what_the_printer_used(self):
        for number, hexagram in self.hexagrams.items():
            for at, text in compare.units(hexagram).items():
                for line in text.split("\n"):
                    with self.subTest(f"{number}.{at}: {line}"):
                        self.assertRegex(line, r"^[„A-ZÄÖÜa-zäöüß][A-Za-zÄÖÜäöüß ,.;:!?„“'()-]*[.,;:!?“]?$")
                        self.assertNotRegex(line, r"  | [,.;:!?“]|[,.;:!?][A-Za-zÄÖÜäöüß]|-$")
                        self.assertEqual(line.count("„"), line.count("“"))


if __name__ == "__main__":
    unittest.main()
