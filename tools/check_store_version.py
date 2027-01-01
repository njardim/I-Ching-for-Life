"""Prove that what goes to a store is not a version for the owner to test.

    python3 tools/check_store_version.py app-release.apk i-ching-for-life.aab
    python3 tools/check_store_version.py Runner.app/Frameworks/App.framework/App
    python3 tools/check_store_version.py --test-version app-release.apk

All that only test versions show is in ``app/lib/preview.dart``, and the compiler
leaves it out when the app is built without ``PREVIEW``. This looks for its first
words in the compiled code, for every processor. With ``--test-version`` they must
be there: CI does so on each pull request, or a change in the words or in the
compiler could make this check pass without looking at anything.
"""

from __future__ import annotations

import re
import sys
import zipfile
from pathlib import Path

PREVIEW = Path(__file__).resolve().parents[1] / "app" / "lib" / "preview.dart"


def mark(source: str) -> bytes:
    """The words to look for: the notice that the texts are drafts."""
    notice = re.search(r"const String draftNotice =\s*'([^'\\$]{20,})';", source)
    if not notice:
        raise SystemExit("draftNotice not found in app/lib/preview.dart")
    return notice[1].encode("latin-1")  # How the compiler writes them.


def compiled(path: Path) -> dict[str, bytes]:
    """The compiled Dart in an APK, a bundle or a library, by name."""
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as archive:
            return {
                name: archive.read(name)
                for name in archive.namelist()
                if name.endswith("/libapp.so")
            }
    return {path.name: path.read_bytes()}


def problems(files: dict[str, bytes], words: bytes, test_version: bool) -> list[str]:
    if not files:
        return ["no compiled Dart to look at"]
    wrong = "is not a test version" if test_version else "is a test version, not for a store"
    return [f"{name} {wrong}" for name, code in files.items() if (words in code) != test_version]


def main() -> int:
    paths = [arg for arg in sys.argv[1:] if arg != "--test-version"]
    test_version = len(paths) < len(sys.argv) - 1
    words = mark(PREVIEW.read_text(encoding="utf-8"))
    found = [p for path in paths for p in problems(compiled(Path(path)), words, test_version)]
    if found or not paths:
        print("\n".join(found or ["Which file?"]), file=sys.stderr)
        return 1
    print("A test version." if test_version else "Nothing of a test version in it.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
