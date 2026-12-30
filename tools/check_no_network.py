"""Fail when something that could open a connection reaches the app.

    python3 tools/check_no_network.py
    python3 tools/check_no_network.py --built    # after an Android build

1. Every package that ships in the app, or that runs while it is built, must be
   listed in ``docs/dependencies.md``. A new one, direct or not, stops CI until
   somebody writes down its licence and its network behaviour.
2. Our own Dart, Kotlin, Java and Swift code must not name a network API.
3. With ``--built``: what the compiler put in the app must be in the table of what
   ships, so that nothing that only runs in the build got in.

The permission check on the finished Android build is in
``check_android_release.py``: that is the proof, this is the early warning.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs" / "dependencies.md"
SHIPS, BUILDS = "Ships in the app", "Runs only while the app is built"

# Workspace members are ours; the root package only holds the workspace.
OURS_DIRS = ("app", "packages")

NETWORK_API = {
    ".dart": r"\b(HttpClient|HttpServer|RawSocket|SecureSocket|ServerSocket|Socket|"
    r"RawDatagramSocket|InternetAddress|WebSocket|NetworkImage|NetworkAssetBundle|"
    r"GoogleFonts)\b|\bImage\.network\b|package:(http|dio|web_socket_channel|"
    r"url_launcher|webview_flutter)/",
    ".kt": r"\b(HttpURLConnection|HttpsURLConnection|OkHttpClient|ConnectivityManager|"
    r"WebView|java\.net\.|DownloadManager)",
    ".swift": r"\b(URLSession|NSURLConnection|NWConnection|NWPathMonitor|CFSocket|WKWebView)\b",
}
NETWORK_API[".java"] = NETWORK_API[".kt"]
NETWORK_API[".m"] = NETWORK_API[".swift"]


def shipped_packages() -> set[str]:
    """Names of all packages of the app, without development dependencies.

    The list of Flutter does not tell those that only run in the build apart.
    """
    result = subprocess.run(
        ["flutter", "pub", "deps", "--json"],
        cwd=ROOT, check=True, capture_output=True, text=True,
    )
    graph = json.loads(result.stdout[result.stdout.index("{") :])
    packages = {p["name"]: p for p in graph["packages"]}
    ours = {name for name, p in packages.items() if p["kind"] == "root"}
    todo = [d for name in ours for d in packages[name]["directDependencies"]]
    found: set[str] = set()
    while todo:
        name = todo.pop()
        if name in found:
            continue
        found.add(name)
        todo += packages[name]["directDependencies"]
    return found - ours


def compiled_packages(dependencies: str) -> set[str]:
    """Names of the packages in the list of files that the compiler read."""
    return set(re.findall(r"/hosted/[^/]+/([a-z0-9_]+)-\d[^/]*/", dependencies))


def check_built() -> int:
    lists = list((ROOT / "app/.dart_tool/flutter_build").glob("*/kernel_snapshot_program.d"))
    if not lists:
        print("No build found: run flutter build apk first", file=sys.stderr)
        return 1
    newest = max(lists, key=lambda path: path.stat().st_mtime)
    compiled = compiled_packages(newest.read_text(encoding="utf-8"))
    if extra := compiled - documented_packages(SHIPS):
        print(f"compiled into the app: {', '.join(sorted(extra))}", file=sys.stderr)
        return 1
    print(f"Compiled into the app: {', '.join(sorted(compiled))}.")
    return 0


def documented_packages(*titles: str) -> set[str]:
    text = DOC.read_text(encoding="utf-8")
    found: set[str] = set()
    for title in titles:
        section = text.split(f"\n## {title}\n")[1].split("\n## ")[0]
        found |= set(re.findall(r"^\| `([a-z0-9_]+)`", section, flags=re.M))
    return found


def network_calls() -> list[str]:
    found = []
    for top in OURS_DIRS:
        for path in sorted((ROOT / top).rglob("*")):
            relative = path.relative_to(ROOT)
            if path.suffix not in NETWORK_API or not path.is_file():
                continue
            # Tests do not ship, and one of them names HttpClient to forbid it.
            if {"build", ".dart_tool", "ephemeral", "Pods", "test"} & set(relative.parts):
                continue
            pattern = re.compile(NETWORK_API[path.suffix])
            for number, line in enumerate(path.read_text("utf-8").splitlines(), 1):
                if match := pattern.search(line):
                    found.append(f"{relative}:{number}: {match.group(0)}")
    return found


def main() -> int:
    if "--built" in sys.argv:
        return check_built()
    shipped = shipped_packages()
    documented = documented_packages(SHIPS, BUILDS)
    problems = [
        f"{name} comes with the app but is not in docs/dependencies.md"
        for name in sorted(shipped - documented)
    ]
    problems += [
        f"{name} is in docs/dependencies.md but no longer comes with the app"
        for name in sorted(documented - shipped)
    ]
    problems += [f"network API in our code: {place}" for place in network_calls()]
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print(f"No network API in our code. {len(shipped)} documented packages.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
