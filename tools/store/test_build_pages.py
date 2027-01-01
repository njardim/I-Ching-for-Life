"""The public pages: `python3 -m unittest discover -s tools/store`."""

import re
import unittest
from html import unescape

import build_pages


class Pages(unittest.TestCase):
    def setUp(self):
        self.languages = build_pages.read("content/languages.json")
        self.pages = build_pages.build(self.languages, "reader@example.com")

    def test_the_policy_is_the_one_in_the_app(self):
        for language in (entry["code"] for entry in self.languages):
            page = unescape(self.pages[f"{language}/privacy.html"])
            about = build_pages.read(f"content/{language}/pages.json")["about"]
            privacy = next(p for p in about if p["title"] in build_pages.PRIVACY)
            self.assertGreaterEqual(len(privacy["text"]), 5)
            for text in privacy["text"]:
                self.assertIn(f"<p>{text}</p>", page)
            self.assertIn("mailto:reader@example.com", page)
            self.assertIn("Cristallumnis, Lda.", page)

    def test_the_pages_load_nothing_and_their_links_exist(self):
        for path, html in self.pages.items():
            self.assertNotRegex(html, r"<script|<img|<link|src=|url\(|@import|https?:")
            folder = path.rpartition("/")[0]
            for link in re.findall(r'href="([^"]+)"', html):
                if not link.startswith("mailto:"):
                    self.assertIn(f"{folder}/{link}".lstrip("/"), self.pages)


if __name__ == "__main__":
    unittest.main()
