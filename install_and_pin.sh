#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_APP="$ROOT_DIR/dist/双城时钟.app"
DEST_APP="/Applications/双城时钟.app"
OLD_APP="/Applications/DualClock.app"

# 1. Stop any running instance
pkill -x DualClock 2>/dev/null || true
sleep 0.5

# 2. Replace old DualClock.app with 双城时钟.app in /Applications
rm -rf "$OLD_APP" "$DEST_APP"
cp -R "$SRC_APP" "$DEST_APP"
touch "$DEST_APP"

# 3. Update Dock persistent-apps: remove DualClock.app and pin 双城时钟.app
python3 - << 'PY'
import plistlib, subprocess, urllib.parse

raw = subprocess.check_output(["defaults", "export", "com.apple.dock", "-"])
plist = plistlib.loads(raw)
apps = plist.get("persistent-apps", [])

target_url = "file:///Applications/" + urllib.parse.quote("双城时钟.app") + "/"

filtered = []
already_present = False
for item in apps:
    url = item.get("tile-data", {}).get("file-data", {}).get("_CFURLString", "")
    if "DualClock.app" in url:
        continue
    if url == target_url or urllib.parse.unquote(url).endswith("/双城时钟.app/"):
        already_present = True
    filtered.append(item)

if not already_present:
    filtered.append({
        "tile-data": {
            "file-data": {
                "_CFURLString": target_url,
                "_CFURLStringType": 15,
            }
        }
    })

plist["persistent-apps"] = filtered
new_raw = plistlib.dumps(plist, fmt=plistlib.FMT_BINARY)
p = subprocess.Popen(["defaults", "import", "com.apple.dock", "-"], stdin=subprocess.PIPE)
p.communicate(new_raw)
if p.returncode != 0:
    raise SystemExit(p.returncode)
PY

# 4. Refresh Dock and launch
killall Dock 2>/dev/null || true
sleep 1
open "$DEST_APP"

echo "Installed to $DEST_APP, updated Dock pin, and launched."
