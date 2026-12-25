#!/bin/bash
# Stop and remove HeySiri from this Mac. The data folder (~/heysiri) is kept unless HEYSIRI_PURGE=1.
set -euo pipefail

DATA="${HEYSIRI_DIR:-$HOME/heysiri}"
APP="$HOME/Applications/HeySiri.app"
AGENT="$HOME/Library/LaunchAgents/com.code9.heysiri.plist"
DOMAIN="gui/$(id -u)"

launchctl bootout "$DOMAIN/com.code9.heysiri" 2>/dev/null || true
pkill -f 'hey_siri.py --parent-pid' 2>/dev/null || true
pkill -f "$APP/Contents/MacOS/HeySiri" 2>/dev/null || true
rm -f "$AGENT"
rm -rf "$APP"
if [ "${HEYSIRI_PURGE:-0}" = "1" ]; then
    rm -rf "$DATA"
    echo "Removed app, login item and data folder."
else
    echo "Removed app and login item. Data folder kept at: $DATA"
    echo "To delete it too: rm -rf \"$DATA\""
fi
echo "To clear permissions: System Settings > Privacy & Security > Microphone / Accessibility > remove HeySiri."
