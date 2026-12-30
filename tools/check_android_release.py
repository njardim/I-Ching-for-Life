"""Prove from the finished APK that the Android app cannot use the network.

    python3 tools/check_android_release.py app/build/app/outputs/flutter-apk/app-release.apk

Reads the manifest that is really inside the APK, after every merge, with aapt2
from the Android SDK. The list of permissions is closed: anything not named here
fails, not only the network ones.

It also checks that the database of the journal is there for every processor:
without it the app would open and never save.
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

APPLICATION_ID = "com.cristallumnis.iching"

ALLOWED = {
    # The lock of the app asks for a finger or a face through the system. The user
    # is never asked for this permission, and it gives access to nothing else.
    "android.permission.USE_BIOMETRIC",
    # Added by androidx.core. It belongs to this app, protects its own
    # broadcasts and gives access to nothing.
    f"{APPLICATION_ID}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION",
}


def aapt2() -> str:
    if found := shutil.which("aapt2"):
        return found
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    if sdk:
        tools = [p for p in Path(sdk, "build-tools").glob("*/aapt2") if p.is_file()]
        if tools:
            return str(max(tools, key=lambda p: [int(n) for n in re.findall(r"\d+", p.parent.name)]))
    raise SystemExit("aapt2 not found: set ANDROID_HOME")


def problems(permissions: str, manifest: str) -> list[str]:
    """Check the output of `aapt2 dump permissions` and `aapt2 dump xmltree`."""
    found = []
    package = re.search(r"^package: (\S+)", permissions, flags=re.M)
    if not package or package.group(1) != APPLICATION_ID:
        found.append(f"application ID is {package and package.group(1)}, not {APPLICATION_ID}")
    asked = set(re.findall(r"^uses-permission[^:]*: name='([^']+)'", permissions, flags=re.M))
    found += [f"permission not allowed: {name}" for name in sorted(asked - ALLOWED)]
    if not re.search(r"allowBackup\([^)]*\)=false", manifest):
        found.append("android:allowBackup is not false")
    if not re.search(r"dataExtractionRules\([^)]*\)=@", manifest):
        found.append("android:dataExtractionRules is missing")
    if re.search(r"debuggable\([^)]*\)=true", manifest):
        found.append("the build is debuggable")
    return found


def missing_libraries(files: list[str]) -> list[str]:
    """Check the names of the files inside the APK."""
    libraries = {tuple(name.split("/")[1:]) for name in files if name.startswith("lib/")}
    processors = {processor for processor, _ in libraries}
    if not processors:
        return ["no native library at all"]
    return [
        f"{name} is missing for {processor}"
        for processor in sorted(processors)
        for name in ("libapp.so", "libflutter.so", "libsqlite3.so")
        if (processor, name) not in libraries
    ]


def main() -> int:
    apk = sys.argv[1]
    tool = aapt2()

    def dump(*args: str) -> str:
        return subprocess.run(
            [tool, "dump", *args], check=True, capture_output=True, text=True
        ).stdout

    permissions = dump("permissions", apk)
    print(permissions.strip())
    found = problems(permissions, dump("xmltree", "--file", "AndroidManifest.xml", apk))
    with zipfile.ZipFile(apk) as archive:
        found += missing_libraries(archive.namelist())
    if found:
        print("\n".join(found), file=sys.stderr)
        return 1
    print("No network permission, no unknown permission, no automatic backup, a database.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
