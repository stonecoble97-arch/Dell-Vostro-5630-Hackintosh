# Audio (Realtek ALC3254 + Intel DSP internal microphone)

**Status (maintainer-reported, Vostro 16 5630):** the **internal speakers**, the **headphone jack** and the
**internal microphone** work on the maintainer's unit with macOS Tahoe 26.7.5.

There are **two separate audio paths** in this laptop, and they need two different fixes:

| Path | Hardware | Fixed by |
|---|---|---|
| Speakers and headphones | Realtek **ALC3254** HDA codec | `AppleALC.kext` + `SimpleHDA.kext` + `layout-id` **13** + `alcverbs=1` |
| Internal microphone | **Digital array microphone (DMIC)** on the Intel Smart Sound DSP (cAVS DSL, PCI `8086:51ca`) | `TGLDmic.kext` + boot argument `-tgldmic` + `TGLDmic.driver` plug-in |

The internal microphone is **not** connected to the Realtek codec. No AppleALC layout can make it work; that is why
`TGLDmic` is needed.

## Speakers and headphones (Realtek ALC3254)

| Piece | Setting in `config.plist` | Notes |
|---|---|---|
| Audio controller | `DeviceProperties/Add/PciRoot(0x0)/Pci(0x1f,0x3)/layout-id` = `DQAAAA==` | Layout id **13**, stored as little-endian data (`0D 00 00 00`) |
| `AppleALC.kext` 1.9.9 | `Kernel/Add` #36, enabled | Provides layout 13 for the ALC3254 codec |
| `SimpleHDA.kext` 1.0.1 | `Kernel/Add` #37, enabled, Darwin 25.x only | Restores AppleHDA 600.2 behaviour; Tahoe only |
| Boot argument `alcverbs=1` | `boot-args` | Needed by AppleALC for this codec setup |

So the working path is **AppleALC 1.9.9 + SimpleHDA 1.0.1 + layout-id 13 + `alcverbs=1`**. Changing any one of them
(or running a different macOS than Tahoe) may break speakers or headphones.

## Internal microphone (TGLDmic)

| Piece | Where | Notes |
|---|---|---|
| `TGLDmic.kext` 0.9.4 | `EFI/OC/Kexts`, `Kernel/Add` #38 (after `AppleALC`), enabled | Loads Intel's signed SOF firmware on the DSP and sets up the DMIC capture path |
| Boot argument `-tgldmic` | `boot-args` | Turns the driver on (`-tgldmicoff` turns it off without editing the config) |
| `TGLDmic.driver` | `/Library/Audio/Plug-Ins/HAL/`, installed by `TGLDmic-0.9.4.pkg` (**not in this repository**) | Core Audio plug-in; shows the microphone as **Internal Microphone (TGLDmic)**, 2 channels, 48 kHz |

Install steps:

1. Boot macOS with the generated EFI (the kext is enabled in the template; check with
   `ioreg -l -w0 -p IOService | grep -i TGLDmic` or the release's `tgldmic-probe` tool).
2. Download `TGLDmic-0.9.4.pkg` and `SHA256SUMS` from the
   [IntelSST-DMIC releases page](https://github.com/adjirade/IntelSST-DMIC/releases), check the SHA-256 and open the
   package. It checks that the matching kext is loaded first.
3. Restart. In *System Settings → Sound → Input* pick **Internal Microphone (TGLDmic)** (normally the default
   input). The input volume slider sets the DSP gain.

Notes:

- **Load order matters:** `TGLDmic.kext` must load **after `AppleALC.kext`**; the template puts it there.
- The driver was tested on Raptor Lake (cAVS 2.5, platform family "Raptor Lake"). Other laptops are not covered
  here.
- Source and documentation: [adjirade/IntelSST-DMIC](https://github.com/adjirade/IntelSST-DMIC) (BSD 3-Clause; a
  fork of [labrouss/TGLDmic](https://github.com/labrouss/TGLDmic)).


## Headphones: crackle, volume drop or distortion (ALCPlugFix)

**Status (maintainer-reported):** with `layout-id` 13 the headphone jack works, but on the maintainer's unit
changing the volume or plugging the headphones in could cause crackle, a sudden volume drop or distortion.
The fix is **ALCPlugFix-Swift**: a small root daemon that sends Realtek HD Audio commands (verbs) to the codec on
boot, wake, plug/unplug and unmute. It is installed in macOS, **not** in this repository.

It has three parts:

| Piece | Where | Notes |
|---|---|---|
| Boot argument `alcverbs=1` | `boot-args` in `config.plist` | **Already in the template.** AppleALC 1.5.5 and newer need it so ALCPlugFix can send verbs to the codec |
| `ALCPlugFix-Swift` daemon | `/usr/local/bin/ALCPlugFix` + `/Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist` | Runs as root; restarts itself if it stops (`KeepAlive`) |
| Verb list `ALC295-Dell.plist` | `/usr/local/etc/ALCPlugFix/ALC295-Dell.plist` | Node commands for the Dell ALC295 codec (same family as the ALC3254) |

If your headphones do not crackle or change volume by themselves, you can skip this step.

### Install ALCPlugFix-Swift

1. Download the latest release from
   [black-dragon74/ALCPlugFix-Swift](https://github.com/black-dragon74/ALCPlugFix-Swift/releases). The zip has the
   `ALCPlugFix-Swift` binary, `sample.plist` and an `install.sh`.
2. Save the maintainer's verb list as `ALC295-Dell.plist` (the text is at the end of this section).
3. In Terminal, install the binary and the verb list:

   ```shell
   sudo mkdir -p /usr/local/etc/ALCPlugFix
   sudo cp ALCPlugFix-Swift /usr/local/bin/ALCPlugFix
   sudo cp ALC295-Dell.plist /usr/local/etc/ALCPlugFix/ALC295-Dell.plist
   sudo chmod 755 /usr/local/bin/ALCPlugFix
   sudo chmod 644 /usr/local/etc/ALCPlugFix/ALC295-Dell.plist
   sudo chown root:wheel /usr/local/bin/ALCPlugFix /usr/local/etc/ALCPlugFix/ALC295-Dell.plist
   ```
4. Create `/Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist` with this content:

   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
   	<key>KeepAlive</key>
   	<true/>
   	<key>Label</key>
   	<string>com.black-dragon74.ALCPlugFix</string>
   	<key>ProgramArguments</key>
   	<array>
   		<string>/usr/local/bin/ALCPlugFix</string>
   		<string>/usr/local/etc/ALCPlugFix/ALC295-Dell.plist</string>
   	</array>
   	<key>RunAtLoad</key>
   	<true/>
   	<key>ServiceIPC</key>
   	<false/>
   </dict>
   </plist>
   ```
5. Load the daemon and fix the file permissions:

   ```shell
   sudo chmod 644 /Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist
   sudo chown root:wheel /Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist
   sudo launchctl load -w /Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist
   ```
6. Restart the laptop. Then test the headphones: plug them in, play music and move the volume slider. If macOS
   asks, allow ALCPlugFix in *System Settings → Privacy & Security*.

You can also run `install.sh` from the release zip and give it the verb list path when it asks for it.

**Check:** `sudo launchctl list | grep ALCPlugFix` shows `com.black-dragon74.ALCPlugFix`.
**Undo:** `sudo launchctl unload -w /Library/LaunchDaemons/com.black-dragon74.ALCPlugFix.plist`, delete the three
files, restart.

<details>
<summary>Dell ALC295/ALC3254 verb list (ALC295-Dell.plist)</summary>

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<array>
	<dict>
		<key>Comment</key>
		<string>Command 1</string>
		<key>Enabled</key>
		<true/>
		<key>Node ID</key>
		<string>0x19</string>
		<key>On Boot</key>
		<true/>
		<key>On Connect</key>
		<true/>
		<key>On Disconnect</key>
		<true/>
		<key>On Mute</key>
		<false/>
		<key>On Sleep</key>
		<false/>
		<key>On Unmute</key>
		<true/>
		<key>On Wake</key>
		<true/>
		<key>Param</key>
		<string>0x24</string>
		<key>Verb</key>
		<string>SET_PIN_WIDGET_CONTROL</string>
	</dict>
	<dict>
		<key>Comment</key>
		<string>Command 2</string>
		<key>Enabled</key>
		<true/>
		<key>Node ID</key>
		<string>0x1b</string>
		<key>On Boot</key>
		<true/>
		<key>On Connect</key>
		<true/>
		<key>On Disconnect</key>
		<true/>
		<key>On Mute</key>
		<false/>
		<key>On Sleep</key>
		<false/>
		<key>On Unmute</key>
		<true/>
		<key>On Wake</key>
		<true/>
		<key>Param</key>
		<string>0x20</string>
		<key>Verb</key>
		<string>SET_PIN_WIDGET_CONTROL</string>
	</dict>
	<dict>
		<key>Comment</key>
		<string>Command 3</string>
		<key>Enabled</key>
		<true/>
		<key>Node ID</key>
		<string>0x14</string>
		<key>On Boot</key>
		<false/>
		<key>On Connect</key>
		<false/>
		<key>On Disconnect</key>
		<false/>
		<key>On Mute</key>
		<false/>
		<key>On Sleep</key>
		<false/>
		<key>On Unmute</key>
		<false/>
		<key>On Wake</key>
		<true/>
		<key>Param</key>
		<string>0x40</string>
		<key>Verb</key>
		<string>SET_PIN_WIDGET_CONTROL</string>
	</dict>
</array>
</plist>
```

</details>

## Please do not

- change `layout-id`, or add other `alcid=` / `alc-layout-id` style properties;
- disable either audio kext, or move `SimpleHDA` to other macOS versions without testing;
- remove `-tgldmic` unless you want to turn the internal microphone off;
- treat this as a general-purpose ALC3254 or DMIC solution: it is the configuration that worked on one unit.

## If audio is silent or missing

1. Check the codec kexts: `kmutil showloaded | grep -i -E "AppleALC|SimpleHDA|TGLDmic"`.
2. Make sure `dist/EFI/OC/config.plist` still has the `layout-id` property and the `boot-args` string includes
   `alcverbs=1 -tgldmic` (both are part of the template and are never changed by the build).
3. Speakers/headphones: check *System Settings → Sound → Output* for **Internal Speakers** / **Headphones**. If
   they are missing, confirm you are on macOS Tahoe (Darwin 25).
4. Microphone: check that `TGLDmic-0.9.4.pkg` was installed and that **Internal Microphone (TGLDmic)** is selected in
   *System Settings → Sound → Input*. The microphone also needs microphone permission for the app that records
   (for example Voice Memos).
