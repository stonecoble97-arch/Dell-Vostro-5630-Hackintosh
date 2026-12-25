# HeySiri for macOS

A small background app for Macs without the built-in "Hey Siri" microphone feature (for example Hackintosh laptops with a digital array microphone).
It listens for the words **"Hey Siri"** and then opens Siri by pressing and holding **Command + Space**, like the Siri keyboard shortcut.

- No Dock icon: it runs in the background and starts at login.
- Speech recognition runs on the Mac with [Vosk](https://alphacephei.com/vosk/) (small English model). No audio leaves the Mac.
- The wake word must be the pair **"hey siri"** in that order. "siri" alone does not trigger it.

## Requirements

- macOS with the Xcode Command Line Tools (`xcode-select --install`) - gives `swiftc`, `python3` and `codesign`.
- Internet connection for the first install (Python packages and the speech model, about 68 MB).
- Siri turned on in System Settings. Sign in to an Apple Account for full Siri answers.
- The Siri keyboard shortcut must accept **hold Command + Space** (the macOS default).

## Install

```bash
git clone <this repository> HeySiri
cd HeySiri
bash install.sh
```

`install.sh` does five things:

1. Copies the listener to `~/heysiri` and creates a Python environment there (`vosk`, `sounddevice`, `numpy`).
2. Downloads the Vosk model `vosk-model-small-en-us-0.15` to `~/heysiri`.
3. Builds `~/Applications/HeySiri.app` (Swift) and signs it locally (ad-hoc).
4. Adds a login item: `~/Library/LaunchAgents/com.code9.heysiri.plist`.
5. Starts the app.

Keep the app at `~/Applications/HeySiri.app`. If you move it, macOS may ask for its permissions again.

## Permissions

macOS asks for two permissions the first time:

1. **Microphone** - allow it. The listener needs the microphone to hear "Hey Siri".
2. **Accessibility** - allow it. The app needs it to send Command + Space to Siri.
   System Settings > Privacy & Security > Accessibility > turn **HeySiri** on.

If no dialog appears, add the app by hand in System Settings > Privacy & Security.

## Use

Say **"Hey Siri"** near the Mac (a short pause between "hey" and "siri" is fine, but not more than about 2 seconds).
Siri opens after about 1-2 seconds, then you can speak your request.

Logs:

- `~/heysiri/hey_siri.log` - heard words, `WAKE WORD`, resets after silence.
- `~/heysiri/app.log` - app start, Accessibility state, `SIGUSR1 received`, `posted Cmd+Space`.

Check that it is running:

```bash
pgrep -lf 'HeySiri.app|hey_siri.py'
```

Test the shortcut by hand (opens Siri without the microphone):

```bash
open -n -a ~/Applications/HeySiri.app --args --trigger
```

Test the speech recognition without the microphone (play a 16 kHz mono WAV file, for example made with `say` + `afconvert`):

```bash
~/heysiri/venv/bin/python ~/heysiri/hey_siri.py --wav /tmp/hey.wav
```

## Files

```
HeySiri/
├── HeySiri.swift     background app: runs the listener, sends Command+Space on a signal
├── hey_siri.py       listener: microphone -> Vosk -> wake check -> SIGUSR1 to the app
├── Info.plist        app bundle information (background app, microphone text)
├── build.sh          builds and signs ~/Applications/HeySiri.app
├── install.sh        full install (environment, model, app, login item)
├── uninstall.sh      stops and removes the app and login item
└── README.md
```

Data folder (`~/heysiri`, not in this repository): `venv/`, `vosk-model-small-en-us-0.15/`, `hey_siri.py`, `app.log`, `hey_siri.log`.

## Change settings

Edit `~/heysiri/hey_siri.py`, then restart the app:

| Setting | Where | Default |
|---|---|---|
| Trigger phrase | `is_wake()` and `GRAMMAR` | `hey siri` |
| Wait after a wake-up | `cooldown_until = now + 8.0` | 8 seconds |
| Silence reset | `now - last_change > 2.0` | 2 seconds |
| Siri key and hold time | `HeySiri.swift`: virtual key 49, `usleep(450_000)` | Command + Space, 0.45 s |

After editing `hey_siri.py`, run `launchctl kickstart -k gui/$(id -u)/com.code9.heysiri` to restart.
After editing `HeySiri.swift`, run `bash build.sh` and restart the same way.

## Stop or remove

Stop now (it starts again at next login):

```bash
launchctl bootout gui/$(id -u)/com.code9.heysiri
pkill -f hey_siri.py; pkill -f HeySiri.app
```

Remove completely:

```bash
bash uninstall.sh          # app + login item; keeps ~/heysiri
HEYSIRI_PURGE=1 bash uninstall.sh   # also deletes ~/heysiri
```

## Limits

- Accuracy depends on the microphone and room noise. The small model can miss words or hear false ones; the wake check needs the full pair "hey siri".
- If you pause more than about 2 seconds between "hey" and "siri", it does not trigger.
- It uses about 6% CPU while listening, and the microphone stays on, so battery use is higher.
- Listening stops when the Mac sleeps.
- Siri itself needs an Apple Account signed in for full answers and personal data.
- Tested on Intel x86_64 macOS 26 (Tahoe) with Python 3.9 and a digital array microphone. Other setups are untested.

## How it works

1. `HeySiri.app` (Swift, `LSUIElement` - no Dock icon) starts `~/heysiri/venv/bin/python ~/heysiri/hey_siri.py --parent-pid <pid>`.
2. The Python listener reads 16 kHz mono audio from the default input device in 0.25 s blocks and gives it to Vosk with a small grammar: `hey siri`, `hey`, `siri`, `[unk]`.
3. When the text contains `hey siri` as two adjacent words, it sends `SIGUSR1` to the app and resets the recognizer. It then ignores triggers for 8 seconds.
4. The app posts a Command + Space key down, waits 450 ms, then posts the key up. macOS opens Siri.
5. Partial words are cleared after 2 seconds without change, so an old "hey" cannot pair with a later "siri".

## Credits

- [Vosk](https://alphacephei.com/vosk/) speech recognition (Apache 2.0) and the model `vosk-model-small-en-us-0.15`.
- [python-sounddevice](https://python-sounddevice.readthedocs.io/) and [NumPy](https://numpy.org/).

## License

MIT License - see [LICENSE](LICENSE).
