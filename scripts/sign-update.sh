#!/bin/bash
# Run only on a stable release. Read the GitHub Actions secret from stdin.
set -euo pipefail
cd "$(dirname "$0")/.."
tag="${1:?Expected vMAJOR.MINOR.PATCH}"
[[ "$tag" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || exit 2
prefix="https://github.com/MrainW/MonthlyPlanner/releases/download/$tag/"
sparkle="$(./scripts/sparkle.sh)"
stage="$(mktemp -d "$PWD/build/sign.XXXXXXXX")"
cp build/release/MonthlyPlanner-macOS.zip "$stage/"
# A clean directory prevents a previous archive or feed from entering this release.
"$sparkle/bin/generate_appcast" --ed-key-file - --download-url-prefix "$prefix" "$stage"
python3 - "$stage" "$prefix" "${tag#v}" <<'PY'
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

folder, prefix, version = sys.argv[1:]
zipfile = Path(folder) / 'MonthlyPlanner-macOS.zip'
ns = '{http://www.andymatuschak.org/xml-namespaces/sparkle}'
channel = ET.parse(Path(folder) / 'appcast.xml').getroot().find('channel')
item, = channel.findall('item')
asset, = item.findall('enclosure')
if (channel.findtext(ns + 'bundleIdentifier') != 'org.monthlyplanner.desktop'
        or item.findtext(ns + 'version') != version
        or item.findtext(ns + 'minimumSystemVersion') != '15.0'
        or asset.get('url') != prefix + zipfile.name
        or asset.get('length') != str(zipfile.stat().st_size)
        or not asset.get(ns + 'edSignature')):
    sys.exit('Unexpected Sparkle feed metadata')
PY
grep -q 'sparkle-signatures:' "$stage/appcast.xml"
cp "$stage/appcast.xml" build/release/appcast.xml
