"""Build the fonts in ``app/fonts`` from their originals.

    python3 -m venv /tmp/fonts && /tmp/fonts/bin/pip install fonttools==4.69.1
    /tmp/fonts/bin/python tools/fonts/build_fonts.py --originals DIR

The originals are fetched from Google Fonts into DIR when they are not there, and
checked against the checksums below. The Chinese fonts keep only the characters
the app shows: run this again when ``content/classic.json`` changes or a text
uses a new Chinese character. ``app/test/look_test.dart`` fails if one is
missing.

Offline tooling: it never ships in the app.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "app" / "fonts"
BASE = "https://fonts.gstatic.com/s/"

# Latin with every accent of the languages planned, and of pinyin.
LATIN = "U+0020-024F,U+02BC,U+0300-036F,U+1E00-1EFF,U+2010-2027,U+202F-203A,U+20AC,U+2212"
COIN = "乾隆通寶"
# "boo ciowan", the mint of Beijing, in Manchu.
MANCHU = "ᠪᠣᠣ ᠴᡳᠣᠸᠠᠨ"

ORIGINALS = {
    "EBGaramond-Regular.ttf": (
        "ebgaramond/v33/SlGDmQSNjdsmc35JDF1K5E55YMjF_7DPuGi-6_RUAw.ttf",
        "934aa932b4bc1a75d883f7c3d4d5bbc8278e5e7fcc96d5440bbffd61050cf958",
    ),
    "EBGaramond-SemiBold.ttf": (
        "ebgaramond/v33/SlGDmQSNjdsmc35JDF1K5E55YMjF_7DPuGi-NfNUAw.ttf",
        "b536adfa0f5746cfbd148d8a1a669540366edef2c85c4b49450798a037bd928c",
    ),
    "EBGaramond-Italic.ttf": (
        "ebgaramond/v33/SlGFmQSNjdsmc35JDF1K5GRwUjcdlttVFm-rI7e8QI96.ttf",
        "9d2ca86044b885d085059c7e3bed21d6e31456a81a47761e7ade8cd390ebe71d",
    ),
    "LXGWWenKaiTC-Regular.ttf": (
        "lxgwwenkaitc/v11/w8gDH20td8wNsI3f40DmtXZb48uK.ttf",
        "d0a6217aedfc074f539ec46ad8fc7d74e16567e071bc9796b50e762c9d59d110",
    ),
    "NotoSerifTC-Medium.ttf": (
        "notoseriftc/v37/XLYzIZb5bJNDGYxLBibeHZ0BnHwmuanx8cUaGX9oMOpD.ttf",
        "94e95269f9ed2a07e56b1cedd93efe546f76be471be30e36d2e62d25955ff391",
    ),
    "NotoSansMongolian-Regular.ttf": (
        "notosansmongolian/v24/VdGCAYADGIwE0EopZx8xQfHlgEAMsrToxLs.ttf",
        "179c1928fea0a113415eba47b64b295676da9631a967a14d6576c46f1c36ef58",
    ),
}


def chinese() -> set[str]:
    """Every Chinese character and mark in the content and in the engine."""
    files = [
        *(ROOT / "content").glob("**/*.json"),
        *(ROOT / "packages" / "iching_core" / "lib").glob("**/*.dart"),
        *(ROOT / "app" / "lib").glob("**/*.dart"),
    ]
    files = [f for f in files if f.name != "omens.json"]
    text = "".join(f.read_text(encoding="utf-8") for f in files)
    return set(re.findall(r"[\u3000-\u303f\u3400-\u9fff\uff00-\uffef]", text))


def original(name: str, folder: Path) -> Path:
    url, checksum = ORIGINALS[name]
    path = folder / name
    if not path.exists():
        with urllib.request.urlopen(BASE + url) as answer:
            path.write_bytes(answer.read())
    if hashlib.sha256(path.read_bytes()).hexdigest() != checksum:
        sys.exit(f"{path} is not the file this was built from")
    return path


def cut(name: str, folder: Path, *what: str) -> None:
    source = original(name, folder)
    subset.main(
        [
            str(source),
            *what,
            f"--output-file={TARGET / name}",
            "--layout-features=ccmp,locl,mark,mkmk,kern,liga,calt,init,medi,fina,isol,rlig",
            "--name-IDs=0,1,2,3,4,5,6,13,14,16,17",
            "--no-hinting",
        ]
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--originals", type=Path, required=True)
    folder = parser.parse_args().originals
    folder.mkdir(parents=True, exist_ok=True)
    TARGET.mkdir(exist_ok=True)

    for name in ORIGINALS:
        if name.startswith("EBGaramond"):
            cut(name, folder, f"--unicodes={LATIN}")
    wanted = chinese()
    kai = set(map(chr, TTFont(original("LXGWWenKaiTC-Regular.ttf", folder)).getBestCmap()))
    cut("LXGWWenKaiTC-Regular.ttf", folder, "--text=" + "".join(sorted(wanted & kai)))
    missing = wanted - kai
    print("not in the Kai face, taken from Noto Serif:", "".join(sorted(missing)))
    cut("NotoSerifTC-Medium.ttf", folder, "--text=" + "".join(sorted(missing | set(COIN))))
    cut("NotoSansMongolian-Regular.ttf", folder, f"--text={MANCHU}")
    for path in sorted(TARGET.glob("*.ttf")):
        print(f"{path.name}: {path.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
