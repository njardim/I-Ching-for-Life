"""Checks that the text of Wilhelm in the app is the one of his book.

    python3 -m unittest discover -s tools/wilhelm
"""

import json
import re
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


class WilhelmTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        file = json.loads(compare.TEXT.read_text(encoding="utf-8"))
        cls.hexagrams = file["hexagrams"]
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
