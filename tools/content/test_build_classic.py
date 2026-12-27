"""Tests of the Chinese text the app shows. Needs the books in ``sources/``.

    python3 -m unittest discover -s tools/content
"""

import json
import unittest

import build_classic
from build_classic import texts


class ClassicTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built = build_classic.build()
        cls.hexagrams = cls.built["hexagrams"]

    def test_the_file_in_the_repository_is_current(self):
        saved = json.loads(build_classic.TARGET.read_text(encoding="utf-8"))
        self.assertEqual(saved, self.built)

    def test_every_correction_that_was_decided_is_applied(self):
        decided = [
            d.at
            for d in build_classic.compare.compare()[0]
            if d.shown and d.kind == "zhengyi"
        ]
        self.assertEqual(sorted(self.built["corrections"]), sorted(decided))

    def test_the_corrected_omens(self):
        # 48 line 6 said 無吉, no good fortune, in the Gutenberg copy.
        self.assertEqual(self.hexagrams["48"]["lines"][5], "井收勿幕，有孚元吉。")

    def test_one_spelling_for_each_word(self):
        shown = json.dumps(self.hexagrams, ensure_ascii=False)
        for other in "無於恒":
            self.assertNotIn(other, shown)

    def test_no_commentary_and_no_label_leaks_in(self):
        for number, hexagram in self.hexagrams.items():
            for text in [hexagram["judgement"], hexagram["image"], *hexagram["lines"]]:
                self.assertNotRegex(text, "[曰]：|^初|^上[九六]|[A-Za-z0-9]", number)
                self.assertGreater(len(texts.han(text)), 1, number)


if __name__ == "__main__":
    unittest.main()
