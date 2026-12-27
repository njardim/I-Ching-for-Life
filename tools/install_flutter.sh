#!/usr/bin/env bash
# Install the pinned Flutter SDK into a directory, after checking its SHA-256.
#
#   tools/install_flutter.sh [directory]     default: $HOME/flutter-sdk
#
# Used by CI and by the setup script of the cloud environment. In GitHub Actions
# it also puts the SDK on the PATH of the next steps.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=tools/flutter_version.env
source "$here/flutter_version.env"
target="${1:-$HOME/flutter-sdk}"

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)
    file="linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
    sha="$FLUTTER_SHA256_LINUX_X64" ;;
  Darwin-arm64)
    file="macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip"
    sha="$FLUTTER_SHA256_MACOS_ARM64" ;;
  *) echo "No pinned Flutter for $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac

if [ "$(cat "$target/flutter/version" 2>/dev/null || true)" != "$FLUTTER_VERSION" ] &&
   ! grep -qs "\"frameworkVersion\": \"$FLUTTER_VERSION\"" "$target/flutter/bin/cache/flutter.version.json"; then
  mkdir -p "$target"
  archive="$(mktemp -d)/${file##*/}"
  curl --fail --silent --show-error --location --retry 3 -o "$archive" \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/$file"
  if command -v sha256sum >/dev/null; then
    echo "$sha  $archive" | sha256sum --check --quiet
  else
    echo "$sha  $archive" | shasum -a 256 --check --quiet
  fi
  rm -rf "$target/flutter"
  case "$archive" in
    *.zip) unzip -q "$archive" -d "$target" ;;
    *) tar -xf "$archive" -C "$target" ;;
  esac
  rm -f "$archive"
fi

git config --global --add safe.directory "$target/flutter"
export PATH="$target/flutter/bin:$PATH"
flutter --disable-analytics >/dev/null
dart --disable-analytics >/dev/null
if [ -n "${GITHUB_PATH:-}" ]; then echo "$target/flutter/bin" >> "$GITHUB_PATH"; fi
flutter --version
