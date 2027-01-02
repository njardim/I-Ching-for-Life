"""Build the public pages that the stores ask for: privacy policy and help.

    python3 tools/store/build_pages.py            # into build/pages
    python3 tools/store/build_pages.py --draft    # before there is an address

The privacy policy is the one inside the app, word for word: it is read from
``content/<language>/pages.json``. The rest is in ``store/<language>/pages.json``.
The pages load nothing from anywhere, run no script and keep no cookie.

Standard library only: offline tooling that never ships in the app.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "build" / "pages"
PRIVACY = {"Privacidade", "Privacy"}

STYLE = """
:root { color-scheme: light dark; --paper: #f4eee1; --ink: #1b1917; --soft: #665d50; --link: #3f6b57; }
@media (prefers-color-scheme: dark) {
  :root { --paper: #16171a; --ink: #ede6d8; --soft: #a8a296; --link: #86b79f; }
}
body { margin: 0; background: var(--paper); color: var(--ink);
  font: 1.15rem/1.6 "EB Garamond", Garamond, Georgia, serif; }
main { max-width: 38rem; margin: 0 auto; padding: 3rem 1.5rem 5rem; }
h1 { font-size: 2.2rem; font-weight: 400; line-height: 1.2; margin: 1.5rem 0 .5rem; }
h2 { font-size: 1.35rem; line-height: 1.3; margin: 2.2rem 0 .4rem; }
p { margin: .7rem 0; }
.soft { color: var(--soft); }
a { color: var(--link); }
nav a { display: inline-block; padding: .6rem 1.2rem .6rem 0; }
"""


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def text_file(language: str, name: str) -> str:
    return (ROOT / "store" / language / f"{name}.txt").read_text(encoding="utf-8").strip()


def page(language: str, title: str, body: str) -> str:
    return (
        f'<!doctype html>\n<html lang="{language}">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        f"<title>{escape(title)}</title>\n<style>{STYLE}</style>\n</head>\n"
        f"<body>\n<main>\n{body}\n</main>\n</body>\n</html>\n"
    )


def paragraphs(texts: list[str]) -> str:
    return "\n".join(f"<p>{escape(text).replace(chr(10), '<br>')}</p>" for text in texts)


def build(languages: list[dict], email: str | None) -> dict[str, str]:
    """Every page by its path. Without an [email] they are drafts."""
    pages = {}
    link = (
        f'<a href="mailto:{escape(email)}">{escape(email)}</a>' if email else "[e-mail]"
    )
    for language in (entry["code"] for entry in languages):
        words = read(f"store/{language}/pages.json")
        about = read(f"content/{language}/pages.json")["about"]
        name = text_file(language, "name")
        privacy = next(part for part in about if part["title"] in PRIVACY)
        publisher = about[-1]
        contact = (
            f"<h2>{escape(words['contact'])}</h2>\n"
            f"<p>{escape(words['contactText']).replace('{email}', link)}</p>\n"
            f"<h2>{escape(publisher['title'])}</h2>\n{paragraphs(publisher['text'])}"
        )
        pages[f"{language}/privacy.html"] = page(
            language,
            f"{words['privacy']}, {name}",
            f'<nav><a href="index.html">{escape(name)}</a></nav>\n'
            f"<h1>{escape(words['privacy'])}</h1>\n"
            f'<p class="soft">{escape(words["privacyNote"])}</p>\n'
            f"{paragraphs(privacy['text'])}\n{contact}",
        )
        pages[f"{language}/index.html"] = page(
            language,
            name,
            f"<h1>{escape(name)}</h1>\n"
            f'<p class="soft">{escape(text_file(language, "short-description"))}</p>\n'
            f'<nav><a href="privacy.html">{escape(words["privacy"])}</a></nav>\n'
            f"<h1>{escape(words['support'])}</h1>\n"
            + "\n".join(
                f"<h2>{escape(part['title'])}</h2>\n{paragraphs([part['text']])}"
                for part in words["help"]
            )
            + f"\n{contact}",
        )
    pages["index.html"] = page(
        "en-GB",
        name,
        f"<h1>{escape(name)}</h1>\n<nav>"
        + "\n".join(
            f'<a href="{entry["code"]}/index.html" lang="{entry["code"]}">{escape(entry["name"])}</a>'
            for entry in languages
        )
        + "</nav>",
    )
    return pages


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--draft", action="store_true", help="build without an address")
    draft = parser.parse_args().draft
    email = read("store/publisher.json")["email"]
    if not draft and not re.fullmatch(r"[^@\s]+@[^@\s]+\.[a-z]+", email or ""):
        print("No e-mail address yet: write it in store/publisher.json.", file=sys.stderr)
        return 1
    languages = read("content/languages.json")
    if not draft:
        languages = [e for e in languages if e["on"] and e["status"] == "released"]
        if not languages:
            print("No language is released yet.", file=sys.stderr)
            return 1
    for path, html in build(languages, email).items():
        target = TARGET / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(html, encoding="utf-8")
        print(target.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
