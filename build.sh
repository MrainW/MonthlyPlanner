#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
name="Monthly Planner"
bundle="org.monthlyplanner.desktop"
flags=(-O)
version=1.3.0
minimum="$(sw_vers -productVersion | cut -d. -f1).0"
if [[ "${1:-}" == "--qa" ]]; then
  name="Planner QA"
  bundle="$bundle.qa"
  flags=(-O -DQA)
elif [[ "${1:-}" == "--universal" ]]; then
  if [[ $# -ne 2 || ! $2 =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "Usage: ./build.sh --universal vMAJOR.MINOR.PATCH" >&2
    exit 2
  fi
  version="${2#v}"
  minimum=15.0
elif [[ $# -ne 0 ]]; then
  echo "Usage: ./build.sh [--qa | --universal vMAJOR.MINOR.PATCH]" >&2
  exit 2
fi
mkdir -p build
work="$(mktemp -d "$PWD/build/compile.XXXXXXXX")"
app="$work/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/AppIcon.iconset"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/build/Modules}"
binary="$app/Contents/MacOS/MonthlyPlanner"
update_settings=""
if [[ "${1:-}" != "--qa" ]]; then
  sparkle="$(./scripts/sparkle.sh)"
  public_key="$(cat scripts/sparkle-public-key.txt)"
  [[ "$public_key" =~ ^[A-Za-z0-9+/]{43}=$ ]] || { echo "Invalid Sparkle public key" >&2; exit 1; }
  frameworks="$app/Contents/Frameworks"
  mkdir -p "$frameworks"
  ditto "$sparkle/Sparkle.framework" "$frameworks/Sparkle.framework"
  cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE.txt"
  flags+=(-F "$frameworks" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks)
  update_settings="$(cat <<SETTINGS
<key>SUFeedURL</key><string>https://github.com/MrainW/MonthlyPlanner/releases/latest/download/appcast.xml</string>
<key>SUPublicEDKey</key><string>$public_key</string>
<key>SUEnableAutomaticChecks</key><false/>
<key>SUAllowsAutomaticUpdates</key><false/>
<key>SUAllowsPackageUpdates</key><false/>
<key>SUVerifyUpdateBeforeExtraction</key><true/>
<key>SURequireSignedFeed</key><true/>
<key>SURequireFeedBundleIdentifier</key><true/>
<key>SUSignedFeedFailureExpirationInterval</key><integer>0</integer>
SETTINGS
)"
fi
compile() {
  swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" -module-name MonthlyPlanner \
    Store.swift App.swift "${flags[@]}" "$@"
}
if [[ "${1:-}" == "--universal" ]]; then
  for arch in arm64 x86_64; do
    compile -target "$arch-apple-macosx$minimum" -o "$work/$arch"
  done
  lipo -create "$work/arm64" "$work/x86_64" -output "$binary"
else
  compile -o "$binary"
fi
if [[ ! -f AppIcon.icns || ( "${1:-}" != "--universal" && Icon.swift -nt AppIcon.icns ) ]]; then
  swift -module-cache-path "$CLANG_MODULE_CACHE_PATH" Icon.swift "$work/AppIcon.iconset"
  iconutil -c icns -o AppIcon.icns "$work/AppIcon.iconset"
fi
cp AppIcon.icns "$app/Contents/Resources/"
cp Planner.html "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MonthlyPlanner</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleDisplayName</key><string>$name</string>
<key>CFBundleIdentifier</key><string>$bundle</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>NSHighResolutionCapable</key><true/>
<key>LSMultipleInstancesProhibited</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>LSMinimumSystemVersion</key><string>$minimum</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
$update_settings
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist" >&2
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --all-architectures "$app"
printf '%s\n' "$app"
