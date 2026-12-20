#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tag="${1:?Usage: scripts/package-macos.sh vMAJOR.MINOR.PATCH}"
mkdir -p build
work="$(mktemp -d "$PWD/build/package.XXXXXXXX")"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/build/Modules}"

swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" Store.swift StoreTests.swift -o "$work/StoreTests"
"$work/StoreTests"
app="$(./build.sh --universal "$tag")"
zip=MonthlyPlanner-macOS.zip
ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" "$work/$zip"
ditto -x -k "$work/$zip" "$work/check"
contents="$work/check/Monthly Planner.app/Contents"
codesign --verify --deep --strict --all-architectures "$work/check/Monthly Planner.app"
arches="$(lipo -archs "$contents/MacOS/MonthlyPlanner")"
if [[ " $arches " != *" arm64 "* || " $arches " != *" x86_64 "* ]]; then
  echo "Expected a universal binary, got $arches" >&2
  exit 1
fi
test "$(plutil -extract CFBundleShortVersionString raw "$contents/Info.plist")" = "${tag#v}"
test "$(plutil -extract CFBundleIdentifier raw "$contents/Info.plist")" = org.monthlyplanner.desktop
test "$(plutil -extract LSMinimumSystemVersion raw "$contents/Info.plist")" = 15.0
cmp "$contents/Resources/Planner.html" Planner.html

mkdir -p build/release
(
  cd "$work"
  shasum -a 256 "$zip" > SHA256SUMS.txt
  shasum -a 256 -c SHA256SUMS.txt
)
cp "$work/$zip" "$work/SHA256SUMS.txt" build/release/
echo "Verified $tag for arm64 and x86_64 in build/release/"
