#!/bin/bash
# Print the directory containing a fresh, checksum-verified Sparkle distribution.
set -euo pipefail
cd "$(dirname "$0")/.."
version=2.11.0
sha=34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e
mkdir -p build/deps
archive="$PWD/build/deps/Sparkle-$version.tar.xz"
dest="$(mktemp -d "$PWD/build/deps/sparkle.XXXXXXXX")"
if [[ ! -f "$archive" ]]; then
  curl --fail --silent --show-error --location --proto '=https' --retry 3 \
    "https://github.com/sparkle-project/Sparkle/releases/download/$version/Sparkle-$version.tar.xz" \
    -o "$dest/download"
  mv "$dest/download" "$archive"
fi
echo "$sha  $archive" | shasum -a 256 -c - >&2
tar -xf "$archive" -C "$dest" Sparkle.framework bin LICENSE
codesign --verify --deep --strict --all-architectures "$dest/Sparkle.framework"
printf '%s\n' "$dest"
