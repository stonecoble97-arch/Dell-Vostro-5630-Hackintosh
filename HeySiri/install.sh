#!/bin/bash
# Install HeySiri on this Mac: listener environment, Vosk model, app bundle, login auto-start.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
DATA="${HEYSIRI_DIR:-$HOME/heysiri}"
MODEL_DIR="$DATA/vosk-model-small-en-us-0.15"
MODEL_URL="https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip"
APP="$HOME/Applications/HeySiri.app"
AGENT="$HOME/Library/LaunchAgents/com.code9.heysiri.plist"
DOMAIN="gui/$(id -u)"

if [ "$(uname -s)" != "Darwin" ]; then
    echo "This app runs on macOS only." >&2
    exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
    echo "python3 not found. Install the Xcode Command Line Tools first: xcode-select --install" >&2
    exit 1
fi

echo "1/5 Data folder: $DATA"
mkdir -p "$DATA" "$HOME/Applications" "$HOME/Library/LaunchAgents"
cp "$DIR/hey_siri.py" "$DATA/hey_siri.py"
chmod +x "$DATA/hey_siri.py"

echo "2/5 Python packages (vosk, sounddevice, numpy)"
if [ ! -x "$DATA/venv/bin/python" ]; then
    python3 -m venv "$DATA/venv"
fi
"$DATA/venv/bin/python" -m pip install --quiet --upgrade pip
"$DATA/venv/bin/python" -m pip install --quiet vosk sounddevice numpy

echo "3/5 Speech model (vosk-model-small-en-us-0.15, about 68 MB)"
if [ ! -d "$MODEL_DIR" ]; then
    curl -fL -o "$DATA/model.zip" "$MODEL_URL"
    unzip -q -o "$DATA/model.zip" -d "$DATA"
    rm -f "$DATA/model.zip"
fi

echo "4/5 App bundle"
HEYSIRI_APP="$APP" bash "$DIR/build.sh"

echo "5/5 Login auto-start"
launchctl bootout "$DOMAIN/com.code9.heysiri" 2>/dev/null || true
pkill -f 'hey_siri.py --parent-pid' 2>/dev/null || true
pkill -f "$APP/Contents/MacOS/HeySiri" 2>/dev/null || true
sleep 1
cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>com.code9.heysiri</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/open</string>
        <string>-a</string>
        <string>$APP</string>
    </array>
    <key>RunAtLoad</key><true/>
    <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict>
</plist>
PLIST
launchctl bootstrap "$DOMAIN" "$AGENT"
sleep 2

echo
echo "Done. HeySiri is running and will start at every login."
echo "Now allow two permissions when macOS asks (or in System Settings > Privacy & Security):"
echo "  1. Microphone  - for HeySiri (or Python)"
echo "  2. Accessibility - for HeySiri (needed to send Command+Space to Siri)"
echo "Then say 'Hey Siri' near the Mac. Logs: $DATA/hey_siri.log and $DATA/app.log"
