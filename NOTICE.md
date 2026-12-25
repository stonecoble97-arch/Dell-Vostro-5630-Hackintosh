# Notices and attribution

This repository is licensed under the **Thou Shalt Not Profit License 1.0** ([LICENSE](LICENSE)). That license
requires derivative works to keep it, to retain the notices of the original work, and to carry a prominent notice
that the original work was modified (section 6). This file is that notice.

## Origin and modifications

The EFI in this repository is a **modified version** of
[xiefnity/Vostro-3520-Hackintosh](https://github.com/xiefnity/Vostro-3520-Hackintosh), itself a modified version of
[henriquejsza/Hackintosh-Vostro3520-IrisXe-Tahoe](https://github.com/henriquejsza/Hackintosh-Vostro3520-IrisXe-Tahoe).
According to that repository's `NOTICE.md`, it is in turn a modified version of
[JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe](https://github.com/JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe)
(commit `6b5f049`), which derives from [NootedGreen](https://github.com/sgiammori/NootedGreen) by StezzaPilot. All of
them are distributed under the Thou Shalt Not Profit License 1.0.

This repository adapts that EFI for the **Dell Vostro 16 5630** (Intel Core i7-1360P, Raptor Lake) and was tested on
macOS Tahoe 26.7.5. The differences from the xiefnity repository are:

- **`EFI/OC/config.plist`** differs. It is the working configuration for the Vostro 5630: SMBIOS model
  `MacBookPro16,2`, audio with `layout-id` 13 (Realtek ALC3254) and `alcverbs=1`, graphics with WhateverXe 0.9.0 and
  AMFIAnchor (replacing WhateverXe 0.7.0 and AMFIPass), and the internal microphone fix: **`TGLDmic.kext`** in
  `Kernel/Add` after `AppleALC` plus the boot argument **`-tgldmic`**. The SMBIOS identity is replaced by placeholders
  that `scripts/make-efi.py` fills in. This repository has exactly one configuration.
- **Kexts added** (not in the original): `AMFIAnchor`, `AMFIAnchorInjector`, `AirportItlwm`, `AppleALC`,
  `BlueToolFixup`, `IntelBTPatcher`, `IntelBluetoothFirmware`, `SimpleHDA`, `TGLDmic` and `WhateverXe`.
  (`AMFIPass` from the xiefnity repository is no longer used.)
- **Scripts, tests and documentation:** `scripts/make-efi.py` is a rewrite of the original `make-efi.py` (a new
  program with the same purpose, adapted from it), and the tests and the documentation in `Documentation/` were
  updated for this repository (Vostro 5630 hardware, audio with ALC3254 and the TGLDmic internal microphone fix).

## Third-party components

These statements about the components that came with the original EFI are taken from the original repository's
`NOTICE.md`. The binaries are shipped unmodified from their projects unless stated otherwise.

- **`EFI/OC/Kexts/NootedGreen.kext`** - the binary of the NootedGreen project at commit `6b5f049` of
  JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe, unmodified (TSNPL 1.0). Source: `src/NootedGreen` in that repository
  at that commit. It is shipped but **disabled** in `config.plist`.
- **`EFI/OC/Kexts/RealtekRTL8111.kext`** - release v3.0.0 of
  [Mieze/RTL8111_driver_for_OS_X](https://github.com/Mieze/RTL8111_driver_for_OS_X), unmodified, under the
  **GNU GPL v2 or later** ([licenses/GPL-2.0.txt](licenses/GPL-2.0.txt)). Source: tag `v3.0.0` of that repository.
- **`EFI/OC/Kexts/HoRNDIS.kext`** - release rel9.2 of [jwise/HoRNDIS](https://github.com/jwise/HoRNDIS) (extracted
  from `HoRNDIS-9.2.pkg`), unmodified, under the **GNU GPL v3** ([licenses/GPL-3.0.txt](licenses/GPL-3.0.txt)).
  Source: tag `rel9.2` of that repository.
- **`EFI/OC/Kexts/UTBDefault.kext`** - the USBToolBox default USB port map (the Vostro 5630 port map has not been
  verified; from USBToolBox by dhinakg).
- **`EFI/OC/Kexts/XHCI-unsupported.kext`** - RehabMan, GNU GPL v2 ([licenses/GPL-2.0.txt](licenses/GPL-2.0.txt)).
- **All other components that came with the original EFI** keep their own licenses: OpenCore, Lilu, WhateverGreen,
  VirtualSMC and its SMC plug-ins, NVMeFix, RestrictEvents, BrightnessKeys and CpuTopologyRebuild (Acidanthera and
  contributors); VoodooI2C and VoodooPS2 (their authors); USBToolBox (dhinakg).
- **`EFI/OC/Kexts/TGLDmic.kext`** - version 0.9.4 of [adjirade/IntelSST-DMIC](https://github.com/adjirade/IntelSST-DMIC),
  a fork of [labrouss/TGLDmic](https://github.com/labrouss/TGLDmic), unmodified release build, under the
  **BSD 3-Clause License** (Copyright (c) 2026, Konstantinos (labrouss) and TGLDmic contributors). It drives the
  internal digital microphone (DMIC) through the Intel Smart Sound DSP. The `TGLDmic.driver` Core Audio plug-in from
  `TGLDmic-0.9.4.pkg` is **not** included in this repository.
- **The kexts added in this repository** (`AMFIAnchor`, `AMFIAnchorInjector`, `AirportItlwm`, `AppleALC`,
  `BlueToolFixup`, `IntelBTPatcher`, `IntelBluetoothFirmware`, `SimpleHDA`, `TGLDmic`, `WhateverXe`) are the work of
  their own authors and keep their own licenses, several of which are copyleft. This repository has not itemized
  their license texts or source locations: check each project's repository before redistributing them.
  [Documentation/Components.md](Documentation/Components.md) lists the version of each. The source locations known
  here: `WhateverXe` and `AMFIAnchor` / `AMFIAnchorInjector` are related to
  [b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe), and `TGLDmic` is
  [adjirade/IntelSST-DMIC](https://github.com/adjirade/IntelSST-DMIC) (BSD-3-Clause).
  The companion macOS packages [WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics) and
  `TGLDmic-0.9.4.pkg` are **not** included in this repository.

## Not included

- **No Apple software is included.** `HfsPlus.efi` and the macOS recovery image are downloaded by
  `scripts/make-efi.py` on your own machine.
- **No macOS-side packages are included:** `TGLDmic-0.9.4.pkg` (Core Audio plug-in for the internal microphone) and
  the WhateverXe-Graphics package are downloaded separately from their release pages.
- Apple, macOS and Metal are trademarks of Apple Inc. This project is not affiliated with Apple, Intel or Dell.
