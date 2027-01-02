"""Checks that the text of Legge in the app is the one of his book.

    python3 -m unittest discover -s tools/legge
"""

import json
import re
import unittest

import compare

# The position of each line, as Legge writes it.
PLACES = ("first", "second", "third", "fourth", "fifth", "(?:sixth|topmost)")

# How the images call the two trigrams, by their lines from the bottom.
TRIGRAMS = {
    "111": "heaven|sky",
    "110": "marsh|lake|collection of water",
    "101": "fire|light|lightning|sun|bright",
    "100": "thunder",
    "011": "wind|wood|tree",
    "010": "water|rain|cloud|spring",
    "001": "mountain|hill",
    "000": "earth",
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


class LeggeTest(unittest.TestCase):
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
        for key in ("text", "image"):
            pages = [h["pages"][key] for h in self.hexagrams.values()]
            self.assertEqual(pages, sorted(pages))

    def test_each_line_is_in_its_place_and_of_its_kind(self):
        # Legge names the place of each line, and says if it is divided.
        for number, hexagram in self.hexagrams.items():
            for n, line in enumerate(hexagram["lines"]):
                with self.subTest(f"{number}.{n + 1}"):
                    self.assertRegex(line[:45], PLACES[n])
                    kind = re.search(r"\b(un)?divided\b", line)
                    whole = self.figures[number][n] == "1"
                    self.assertEqual(kind[1] == "un", whole)

    def test_each_image_names_the_trigrams(self):
        for number, hexagram in self.hexagrams.items():
            figure = self.figures[number]
            for trigram in (figure[:3], figure[3:]):
                with self.subTest(number):
                    image = hexagram["image"].lower()
                    self.assertRegex(image, TRIGRAMS[trigram])

    def test_the_table_of_the_trigrams(self):
        # Its words stand sideways, and were copied from the page.
        self.assertEqual(set(self.trigrams), set(NAMES.values()))
        for figure, name in NAMES.items():
            with self.subTest(name):
                trigram = self.trigrams[name]
                self.assertEqual(trigram["page"], 32)
                self.assertRegex(trigram["image"].lower(), TRIGRAMS[figure])

    def test_only_what_the_printer_used(self):
        for number, hexagram in self.hexagrams.items():
            passages = compare.units(hexagram) | {"image": hexagram["image"]}
            for at, text in passages.items():
                with self.subTest(f"{number}.{at}"):
                    self.assertRegex(text, r"^[A-Za-zăâîûüÎƷ ,.;:!?()=‘’—_-]+[.!?]’?$")
                    self.assertNotRegex(text, r"  |— | —| [,.;:!?)]|[,.;:][A-Za-z]")
                    self.assertEqual(text.count("_") % 2, 0)


if __name__ == "__main__":
    unittest.main()
