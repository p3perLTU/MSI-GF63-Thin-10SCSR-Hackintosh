# MSI GF63 Thin 10SCSR – OpenCore Hackintosh (macOS Tahoe 26)

OpenCore EFI for the **MSI GF63 Thin 10SCSR** (Comet Lake-H, Intel UHD 630 + GTX 1650 Ti Max-Q), running **macOS Tahoe 26.7.3** in dual boot with Windows.

Besides the usual stuff, this EFI has three things that are hard to find for MSI GF63 laptops:

- **HDMI output on the Intel iGPU** (through the LSPCON chip), with correct colors and 1080p @ 120 Hz
- **Fn+F7 fan modes** (Auto → Silent → Basic → Cooler Boost) with an on-screen notification
- **Fn+↑ / Fn+↓ brightness keys** working through the original EC events

> ⚠️ **PlatformInfo is blanked.** Generate your own SMBIOS (`MacBookPro16,3`) with [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) and fill in `SystemSerialNumber`, `MLB`, `SystemUUID` and `ROM` before booting. Never use someone else's serial.

## Hardware

| Component | Model |
|---|---|
| Laptop | MSI GF63 Thin 10SCSR (MS-16R4) |
| CPU | Intel Core i5/i7 10th gen H (Comet Lake) |
| iGPU | Intel UHD 630 (spoofed as `0x3E9B`) |
| dGPU | NVIDIA GTX 1650 Ti Max-Q – disabled (`SSDT-Disable_GPU_PEG0`) |
| Wi-Fi / BT | Intel AX201 |
| Trackpad | I2C HID (VoodooI2C) |
| EC firmware | `16R4EMS1` |

## What works

- [x] QE/CI graphics, internal display, brightness (with smoother)
- [x] **Fn+↑ / Fn+↓ brightness** (`SSDT-BKEY`)
- [x] **HDMI on iGPU** – 1080p @ 120 Hz, correct colors, detected at boot (see below)
- [x] **Fn+F7 fan modes** incl. Cooler Boost (`SSDT-MSIFAN` + Hammerspoon notification)
- [x] CPU power management (XCPM)
- [x] Wi-Fi (`itlwm` + [HeliPort](https://github.com/OpenIntelWireless/HeliPort)), Bluetooth
- [x] USB (USBToolBox map, 11 ports incl. USB 3.0 / Type-C)
- [x] Trackpad with gestures, tap-to-click
- [x] Sleep / wake, battery
- [x] Apple ID, iMessage, App Store (with your own SMBIOS)

## What doesn't

- NVIDIA GPU (no driver for Turing in modern macOS) – all games/CUDA stay in Windows
- AirDrop / Handoff / native Wi-Fi menu (Intel card)
- HDMI above 120 Hz – 144 Hz appears with the pixel-clock override but gives "No signal" (LSPCON limit under macOS)
- Fn+F2 / F3 / F10 (they don't send any EC event on this model)
- Internal audio: `layout-id 29` is set but **untested** – my unit's codec is faulty, I use a USB sound card

## BIOS

- SG Mode: **Muxless** (don't change)
- Secure Boot: Disabled
- Above 4G MMIO: Enabled (optional)
- CFG Lock is handled with `AppleXcpmCfgLock` quirk

## The interesting parts

### HDMI on the Intel iGPU (LSPCON)

On this laptop the HDMI port is wired to the **Intel iGPU via an LSPCON (DP → HDMI 2.0) chip**, not to the NVIDIA card. Getting it working took a lot of trial and error; the hotplug log (`log show ... "Hot_Plug"`) showed `FB-1: Hot plug on port2`, meaning macOS saw the cable on DDI-C but had no framebuffer mapped there.

Working `DeviceProperties` for `PciRoot(0x0)/Pci(0x2,0x0)`:

| Key | Value | Why |
|---|---|---|
| `AAPL,ig-platform-id` | `00009B3E` | 0x3E9B0000 |
| `device-id` | `9B3E0000` | UHD 630 spoof |
| `framebuffer-portcount` | `02000000` | |
| `framebuffer-con1-index` | `02000000` | **port-number 6 = DDI-C** (index 1 = DDI-B, wrong port) |
| `framebuffer-con1-busid` | `02000000` | DDI-C |
| `framebuffer-con1-type` | `00080000` | **HDMI** – with DP type colors are purple/green |
| `enable-lspcon-support` | `01000000` | |
| `framebuffer-con1-has-lspcon` | `01000000` | |
| `framebuffer-con1-preferred-lspcon-mode` | `01000000` | PCON |
| `framebuffer-con2-index` | `FFFFFFFF` | disable unused connector |

Plus boot-arg **`igfxonln=1`** so the monitor is detected at boot (without it you have to re-plug the cable after every boot).

Optional: `Extras/DisplayProductID-b467` is an EDID override for an **AOC 27G4HA** that forces RGB only. Only useful for that monitor; generate your own for others. Install to `/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-5e3/`.

### Fn+F7 fan modes (`SSDT-MSIFAN`)

Fn+F7 sends PS/2 scancode `e00a`. A VoodooPS2 `Custom PS2 Map` (`e00a=e0f0`) routes it to the ACPI method `PS2K.RKA0`, which writes the MSI EC directly:

| Mode | EC `0xF4` | EC `0x98` bit 7 |
|---|---|---|
| Auto | `0x0D` | 0 |
| Silent | `0x1D` | 0 |
| Basic | `0x4D` | 0 |
| Cooler Boost | `0x0D` | 1 |

Register addresses come from the [msi-ec](https://github.com/BeardOverflow/msi-ec) Linux project. The SSDT checks that the EC firmware string at `0xA0` is `16R4EMS1` and **does nothing on any other EC**. If your EC firmware is different, check msi-ec for your config before changing it.

Each mode sends F16–F19 to macOS. [Hammerspoon](https://www.hammerspoon.org) shows the notification – see `Extras/hammerspoon-init.lua`.

### Brightness keys (`SSDT-BKEY`)

Fn+↓ / Fn+↑ fire EC queries `_QB7` / `_QB8`. They're renamed to `XQB7` / `XQB8` (ACPI patches) and the SSDT sends `Notify(PS2K, 0x0405/0x0406)` to VoodooPS2 under macOS, calling the original methods on other OSes.

Decompiled sources for both SSDTs are in `ACPI-src/`.

## Notes

- Boot-args include `-v debug=0x100 keepsyms=1` (verbose). Remove `-v` for a graphical boot.
- The USB map (`UTBMap.kext`) is made for this exact model; re-map with [USBToolBox](https://github.com/USBToolBox/tool) if your ports differ.
- Built with [OpCore Simplify](https://github.com/lzhoang2801/OpCore-Simplify) as a base, then hand-tuned.

## Credits

[Acidanthera](https://github.com/acidanthera) (OpenCore, Lilu, WhateverGreen, VirtualSMC, AppleALC), [OpenIntelWireless](https://github.com/OpenIntelWireless), [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [USBToolBox](https://github.com/USBToolBox), [msi-ec](https://github.com/BeardOverflow/msi-ec), [Dortania guides](https://dortania.github.io).

---

🇱🇹 Lietuviškai: OpenCore EFI MSI GF63 Thin 10SCSR nešiojamajam (macOS Tahoe). Veikia HDMI per Intel grafiką, Fn+F7 ventiliatorių režimai ir ryškumo klavišai. Prieš naudodami būtinai susigeneruokite savo SMBIOS serijos numerį.
