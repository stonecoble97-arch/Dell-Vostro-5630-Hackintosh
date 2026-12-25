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
