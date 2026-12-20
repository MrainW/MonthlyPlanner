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
for binary in "$contents/MacOS/MonthlyPlanner" "$contents/Frameworks/Sparkle.framework/Sparkle"; do
  arches="$(lipo -archs "$binary")"
  if [[ " $arches " != *" arm64 "* || " $arches " != *" x86_64 "* ]]; then
    echo "Expected a universal binary, got $arches for $binary" >&2
    exit 1
  fi
done
test "$(plutil -extract CFBundleShortVersionString raw "$contents/Info.plist")" = "${tag#v}"
test "$(plutil -extract CFBundleIdentifier raw "$contents/Info.plist")" = org.monthlyplanner.desktop
test "$(plutil -extract LSMinimumSystemVersion raw "$contents/Info.plist")" = 15.0
test "$(plutil -extract CFBundleVersion raw "$contents/Info.plist")" = "${tag#v}"
test "$(plutil -extract SUPublicEDKey raw "$contents/Info.plist")" = "$(cat scripts/sparkle-public-key.txt)"
test "$(plutil -extract SUFeedURL raw "$contents/Info.plist")" = 'https://github.com/MrainW/MonthlyPlanner/releases/latest/download/appcast.xml'
for required in SUVerifyUpdateBeforeExtraction SURequireSignedFeed SURequireFeedBundleIdentifier; do
  test "$(plutil -extract "$required" raw "$contents/Info.plist")" = true
done
cmp "$contents/Resources/Planner.html" Planner.html

mkdir -p build/release
(
  cd "$work"
  shasum -a 256 "$zip" > SHA256SUMS.txt
  shasum -a 256 -c SHA256SUMS.txt
)
cp "$work/$zip" "$work/SHA256SUMS.txt" build/release/
echo "Verified $tag for arm64 and x86_64 in build/release/"
