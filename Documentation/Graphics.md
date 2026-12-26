# Graphics (Intel Iris Xe, internal eDP display)

**Status (maintainer-reported):** graphics acceleration and the internal eDP display work on the maintainer's
Vostro 16 5630. This repository treats that configuration as a known-good unit: it is shipped **exactly as it was
working**, and the build script never touches it.

## What provides graphics

| Piece | Where | Notes |
|---|---|---|
| **WhateverXe 0.9.0** (`org.b00t0x.WhateverXe`) | `Kernel/Add` #2, enabled | Iris Xe (Alder/Raptor Lake) acceleration. Needs Lilu (the EFI has 1.7.3) and must load **after** Lilu. |
| **AMFIAnchor 0.1.2** (`org.b00t0x.AMFIAnchor`) + **AMFIAnchorInjector 1.0.0** | `Kernel/Add` #3 and #4, enabled | AMFI anchor required by WhateverXe 0.8.3+ and the Graphics package (config comments); the injector is a codeless signing anchor. Do not replace them with upstream AMFIPass. |
| `WhateverGreen`, `NootedGreen` | `Kernel/Add` #27, #28, **disabled** | Present in the folder but off. The config comments say they must **never** load together with WhateverXe. |
| Backlight | `SSDT-PNLF.aml` + `BrightnessKeys.kext` | PNLF device under `GFX0`; brightness hot-keys. |
| Boot arguments | `NVRAM/Add/7C436110-…/boot-args` | See below. |

There are **no GPU entries in `DeviceProperties`** (no `AAPL,ig-platform-id`, no framebuffer patches): the only
device property in the whole config is the audio `layout-id`. The display setup is handled inside WhateverXe.

### Boot arguments (as shipped)

```
keepsyms=1 -vi2c-force-polling -allow3d -disablegfxfirmware -wexdbg alcverbs=1 -tgldmic
```

| Argument | Belongs to | Note |
|---|---|---|
| `-allow3d`, `-disablegfxfirmware`, `-wexdbg` | WhateverXe (these strings are in its binary) | Their exact meaning is defined by WhateverXe's author; this project does not reinterpret them. |
| `-vi2c-force-polling` | VoodooI2C | Makes the I2C-HID stack poll instead of using interrupts. |
| `alcverbs=1` | AppleALC | Part of the ALC3254 audio setup - see [Audio](Audio.md). |
| `-tgldmic` | TGLDmic | Turns on the internal microphone driver. `-tgldmicoff` turns it off without editing the config. |
| `keepsyms=1` | macOS kernel | Keeps kernel symbols in panic reports. |

There is **no `-v`**: boot is deliberately non-verbose. To see verbose output while debugging, add `-v` to the
`boot-args` string in the *template* `EFI/OC/config.plist`, rebuild, and remove it again afterwards (it slows boot).
Do not edit `dist/EFI/OC/config.plist` by hand - the next build replaces it.

### Related security settings

The EFI runs with a reduced SIP configuration and no secure boot model:

- `NVRAM … csr-active-config` = `03080000` → `0x00000803` = `CSR_ALLOW_UNTRUSTED_KEXTS` (0x1) +
  `CSR_ALLOW_UNRESTRICTED_FS` (0x2) + `CSR_ALLOW_UNAUTHENTICATED_ROOT` (0x800).
- `Misc/Security/SecureBootModel` = `Disabled`, `Vault` = `Optional`.

WhateverXe's and WhateverXe-Graphics' READMEs both specify `csr-active-config` = `03080000` (`0x803`) and say that
full SIP is unsupported. Whether `SecureBootModel=Disabled` is required has not been determined. They are documented
here because they are part of the working state. Do not tighten them without testing.

## After installing macOS: the WhateverXe-Graphics package

**You might have to install the [WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics/releases) package
after installing macOS to get the GPU working.** The kext in this EFI is only half of the setup: WhateverXe's README
includes installing the latest Graphics package from within macOS, then restarting, in its installation steps. The
package carries signed graphics driver files; per its README it installs under `/Library`, rebuilds the auxiliary
kernel collection and does not change the EFI or SIP. It is **not part of this repository** and the build script does
not download it. How to install it: [Installation, step 6](Installation.md#6-gpu-acceleration-after-installing-macos).

What those two READMEs ask for, and what this EFI has (summarised from them; this project has not re-verified it):

| Requirement | In this EFI |
|---|---|
| macOS Tahoe **26.7 or newer** | Up to you: check *About This Mac*, update macOS if needed |
| OpenCore with Lilu, WhateverXe and AMFIAnchor (upstream AMFIPass is no substitute) | Lilu, WhateverXe 0.9.0, AMFIAnchor 0.1.2 and AMFIAnchorInjector are included and enabled |
| `csr-active-config` = `03080000` (`0x803`) | Set as shipped |
| WhateverGreen must not be enabled together with WhateverXe | Disabled as shipped |

**Version pairing.** Both projects say to use the *latest* WhateverXe and WhateverXe-Graphics releases together. This
EFI ships **WhateverXe 0.9.0** with **AMFIAnchor 0.1.2** and **AMFIAnchorInjector 1.0.0**, and was tested on macOS
Tahoe 26.7.5. Install the matching WhateverXe-Graphics package; if graphics misbehave, check the package version
first. Experimental sleep/wake support is not used here; sleep remains limited to hibernate only. See
[NOTICE.md](../NOTICE.md) and [Components](Components.md) for versions.


## HDMI monitor shows wrong colours (display override)

**Status (maintainer-reported):** on the maintainer's unit an HDMI monitor showed wrong colours with WhateverXe
0.9.0. The monitor's EDID says it supports "deep colour" (10-bit) and YCbCr, and macOS then picks a mode that this
WhateverXe build does not handle well.

The fix is a **macOS display override**: a file with a copy of the monitor's EDID with the deep-colour and YCbCr
claims removed. macOS then uses plain 8-bit RGB. It is a plain file under
`/Library/Displays/Contents/Resources/Overrides/`. It does **not** change the EFI or any kext, and it is **not**
part of this repository. You need to do this once for each HDMI monitor that shows the problem.

### Steps (macOS, HDMI monitor plugged in and turned on)

1. Save the Perl script below as `fix-hdmi-edid.pl` (for example in your home folder).
2. Run it:

   ```shell
   sudo perl ~/fix-hdmi-edid.pl
   ```
   It prints `Wrote override for display ... -> /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-.../DisplayProductID-...`.
3. Unplug the HDMI cable and plug it in again, or restart the laptop. The external screen should now show correct
   colours.

**Check:** `ls -la /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-*/` shows the override file.
**Undo:** delete that file, then unplug/plug the HDMI cable or restart.

If the script says *No external display found* or *could not read its EDID*, unplug and plug the HDMI cable, wait
5 seconds and run it again. Files made by this script contain the marker `EDIDStandardRGBAuto`; the script does not
touch other override files.

<details>
<summary>fix-hdmi-edid.pl</summary>

```perl
#!/usr/bin/perl
# Vostro 5630 / WhateverXe 0.9.0: HDMI colour fix.
# Writes a macOS display override with deep colour and YCbCr removed from the EDID.
# Run on macOS with the HDMI monitor plugged in:  sudo perl fix-hdmi-edid.pl
use strict;
use warnings;
use MIME::Base64;

my $ROOT = '/Library/Displays/Contents/Resources/Overrides';
my $MARK = 'EDIDStandardRGBAuto';

sub patch_edid {
    my @e = unpack('C*', shift);
    return undef if @e < 256 || @e % 128;
    my $changed = 0;
    for (my $b = 128; $b + 128 <= @e; $b += 128) {
        next unless $e[$b] == 0x02;                     # CTA-861 extension block
        my $before = join(',', @e[$b .. $b+127]);
        $e[$b+3] &= ~0x30 & 0xff;                       # no YCbCr 4:4:4 / 4:2:2
        my $end = $e[$b+2]; $end = 127 if $end < 4 || $end > 127;
        for (my $i = $b + 4; $i < $b + $end; ) {
            my $tag = $e[$i] >> 5; my $len = $e[$i] & 31;
            last if $i + $len >= $b + 127;
            if ($tag == 3 && $len >= 6 && $e[$i+1]==0x03 && $e[$i+2]==0x0c && $e[$i+3]==0x00) {
                $e[$i+6] &= ~0x78 & 0xff;               # HDMI VSDB: no deep colour
            }
            if ($tag == 3 && $len >= 7 && $e[$i+1]==0xd8 && $e[$i+2]==0x5d && $e[$i+3]==0xc4) {
                $e[$i+7] &= ~0x07 & 0xff;               # HDMI Forum VSDB: no deep colour 4:2:0
            }
            $i += $len + 1;
        }
        my $s = 0; $s += $e[$b+$_] for 0..126;
        $e[$b+127] = (256 - $s % 256) % 256;
        $changed = 1 if join(',', @e[$b .. $b+127]) ne $before;
    }
    return $changed ? pack('C*', @e) : undef;
}

sub plist_xml {
    my ($v, $p, $name, $edid) = @_;
    my $b64 = encode_base64($edid, '');
    my $n = defined $name ? "\t<key>DisplayProductName</key>\n\t<string>$name</string>\n" : "";
    return <<"X";
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>DisplayProductID</key><integer>$p</integer>
	<key>DisplayVendorID</key><integer>$v</integer>
$n	<key>IODisplayEDID</key><data>$b64</data>
	<key>$MARK</key><true/>
</dict>
</plist>
X
}

my @disp;
for my $line (split /\n/, `/usr/sbin/ioreg -lw0 -r -c AppleDisplay`) {
    if ($line =~ /\+-o \S+\s+<class (\S+),/) { push @disp, { class => $1 }; next; }
    next unless @disp;
    $disp[-1]{v}    = $1 if $line =~ /^\s*"DisplayVendorID" = (\d+)/;
    $disp[-1]{p}    = $1 if $line =~ /^\s*"DisplayProductID" = (\d+)/;
    $disp[-1]{name} = $1 if $line =~ /^\s*"DisplayProductName" = "([^"]*)"/;
    $disp[-1]{edid} = $1 if $line =~ /^\s*"IODisplayEDID" = <([0-9a-fA-F]+)>/;
}

if (!@disp) {
    print "No external display found. Plug in the HDMI monitor, wait 5 seconds, and run again.\n";
    exit 1;
}

my ($done, $failed) = (0, 0);
for my $d (@disp) {
    next unless $d->{class} eq 'AppleDisplay';
    my ($v, $p, $hex, $name) = @$d{qw(v p edid name)};
    if (!defined $v || !defined $p || !$hex) {
        print "Found a display but could not read its EDID. Unplug and plug the HDMI cable, then run again.\n";
        $failed++; next;
    }
    my $new = patch_edid(pack('H*', $hex));
    my $dir  = sprintf('%s/DisplayVendorID-%x', $ROOT, $v);
    my $file = sprintf('%s/DisplayProductID-%x', $dir, $p);
    if (defined $new) {
        system('/bin/mkdir', '-p', $dir) == 0 or do { print "Could not make folder $dir\n"; $failed++; next; };
        open my $out, '>', "$file.tmp" or do { print "Could not write $file.tmp: $!\n"; $failed++; next; };
        print $out plist_xml($v, $p, $name, $new);
        close $out or do { print "Could not save $file.tmp: $!\n"; $failed++; next; };
        chmod 0644, "$file.tmp";
        rename "$file.tmp", $file or do { print "Could not move file to $file: $!\n"; $failed++; next; };
        printf "Wrote override for display %04x:%04x -> %s (%d bytes)\n", $v, $p, $file, -s $file;
        $done++;
    } elsif (-e $file && open my $fh, '<', $file) {
        local $/; my $old = <$fh>; close $fh;
        if ($old =~ /$MARK/) {
            printf "Override for display %04x:%04x is already in place: %s\n", $v, $p, $file;
            $done++;
        } else {
            printf "Display %04x:%04x has an override file not made by this script; left it alone: %s\n", $v, $p, $file;
            $failed++;
        }
    } else {
        printf "Display %04x:%04x does not advertise deep colour or YCbCr; no override needed.\n", $v, $p;
    }
}
exit(($done && !$failed) ? 0 : ($done ? 0 : 2));
```

</details>

## Please do not

- enable `WhateverGreen` or `NootedGreen`, or add framebuffer / `AAPL,ig-platform-id` properties;
- reorder the kexts (Lilu → WhateverXe → AMFIAnchor → AMFIAnchorInjector …);
- swap AMFIAnchor or AMFIAnchorInjector for another build;
- remove `SSDT-PNLF` or `BrightnessKeys` if you want working brightness.

## If graphics do not work on your unit

1. Make sure you booted the **generated** EFI from `dist/`, not the template, and that the OpenCore log/boot-args
   are what you expect.
2. Confirm you are on macOS Tahoe. This EFI and its Wi-Fi/audio kexts target Darwin 25.x.
3. Unit-to-unit differences (different display panel, resolution, BIOS version) are possible and are **not covered**
   by this project. When reporting a problem, include the panel model, BIOS version and what you see - but strip
   your identity first (see [Troubleshooting](Troubleshooting.md)).
