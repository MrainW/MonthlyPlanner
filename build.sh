#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
name="Monthly Planner"
bundle="org.monthlyplanner.desktop"
flags=(-O)
if [[ "${1:-}" == "--qa" ]]; then
  name="Planner QA"
  bundle="$bundle.qa"
  flags=(-O -DQA)
fi
mkdir -p build
work="$(mktemp -d "$PWD/build/compile.XXXXXXXX")"
app="$work/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/AppIcon.iconset"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/build/Modules}"
swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" Store.swift App.swift "${flags[@]}" -o "$app/Contents/MacOS/MonthlyPlanner"
if [[ ! -f AppIcon.icns || Icon.swift -nt AppIcon.icns ]]; then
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
<key>CFBundleShortVersionString</key><string>1.1.1</string>
<key>CFBundleVersion</key><string>3</string>
<key>NSHighResolutionCapable</key><true/>
<key>LSMultipleInstancesProhibited</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>LSMinimumSystemVersion</key><string>$(sw_vers -productVersion | cut -d. -f1).0</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
printf '%s\n' "$app"
