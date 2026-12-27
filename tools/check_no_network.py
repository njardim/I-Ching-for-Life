"""Fail when something that could open a connection reaches the app.

    python3 tools/check_no_network.py

1. Every package that ships in the app must be listed in ``docs/dependencies.md``.
   A new one, direct or not, stops CI until somebody writes down its licence and
   its network behaviour.
2. Our own Dart, Kotlin, Java and Swift code must not name a network API.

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
    """Names of all packages in the app, without development dependencies."""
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


def documented_packages() -> set[str]:
    section = DOC.read_text(encoding="utf-8").split("## Ships in the app")[1]
    section = section.split("\n## ")[0]
    return set(re.findall(r"^\| `([a-z0-9_]+)`", section, flags=re.M))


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
    shipped, documented = shipped_packages(), documented_packages()
    problems = [
        f"{name} ships in the app but is not in docs/dependencies.md"
        for name in sorted(shipped - documented)
    ]
    problems += [
        f"{name} is in docs/dependencies.md but no longer ships in the app"
        for name in sorted(documented - shipped)
    ]
    problems += [f"network API in our code: {place}" for place in network_calls()]
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print(f"No network API in our code. {len(shipped)} documented packages ship.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
