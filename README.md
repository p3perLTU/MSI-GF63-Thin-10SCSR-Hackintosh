# MSI GF63 Thin 10SCSR – OpenCore Hackintosh (macOS Tahoe 26)

OpenCore EFI for the **MSI GF63 Thin 10SCSR** (Comet Lake-H, Intel UHD 630 + GTX 1650 Ti Max-Q), running **macOS Tahoe 26.7.3** in dual boot with Windows.

Besides the usual stuff, this EFI has three things that are hard to find for MSI GF63 laptops:

- **HDMI output on the Intel iGPU** (through the LSPCON chip), with correct colors and 1080p @ 120 Hz
- **Fn+F7 fan modes** (Auto → Silent → Basic → Cooler Boost) with an on-screen notification
- **Fn+↑ / Fn+↓ brightness keys** working through the original EC events
- **Optional: the GTX 1650 Ti as a Metal 4 GPU** with the experimental [NullMoth driver](https://github.com/nullmoth/nvidia-macos-driver) (see below)

> ⚠️ **PlatformInfo is blanked.** Generate your own SMBIOS (`MacBookPro16,3`) with [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) and fill in `SystemSerialNumber`, `MLB`, `SystemUUID` and `ROM` before booting. Never use someone else's serial.

## Hardware

| Component | Model |
|---|---|
| Laptop | MSI GF63 Thin 10SCSR (MS-16R4) |
| CPU | Intel Core i5/i7 10th gen H (Comet Lake) |
| iGPU | Intel UHD 630 (spoofed as `0x3E9B`) |
| dGPU | NVIDIA GTX 1650 Ti Max-Q – disabled by default (`SSDT-Disable_GPU_PEG0`), optional NullMoth driver |
| Wi-Fi / BT | Intel AX201 |
| Trackpad | I2C HID (VoodooI2C) |
| EC firmware | `16R4EMS1` |

## What works

- [x] QE/CI graphics, internal display, brightness (smooth, Windows-like linear steps)
- [x] **Fn+↑ / Fn+↓ brightness** (`SSDT-BKEY`)
- [x] **HDMI on iGPU** – 1080p @ 120 Hz, correct colors, detected at boot (see below)
- [x] **Fn+F7 fan modes** incl. Cooler Boost (`SSDT-MSIFAN` + Hammerspoon notification)
- [x] CPU power management (XCPM)
- [x] Wi-Fi (`itlwm` + [HeliPort](https://github.com/OpenIntelWireless/HeliPort)), Bluetooth
- [x] USB (USBToolBox map, 11 ports incl. USB 3.0 / Type-C)
- [x] Trackpad with gestures, tap-to-click
- [x] Sleep / wake, battery
- [x] **Correct battery % on AC plug/unplug** (`SSDT-BATFIX`, no more 1 % for a minute)
- [x] Apple ID, iMessage, App Store (with your own SMBIOS)
- [x] TRIM on the SATA SSD (`sudo trimforce enable`)

## What doesn't

- NVIDIA GPU as the display GPU – the panel and HDMI are wired to the Intel iGPU (muxless), so the NVIDIA card can only render for apps that pick it (see the NullMoth section)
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

Plus boot-arg **`igfxonln=1`** so the monitor is detected at boot. Trade-off: macOS then keeps a "ghost" display after you unplug the cable. If you unplug often, remove `igfxonln=1` – hot-plug then works properly, but a monitor that is already connected at boot needs to be re-plugged once.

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

### Smoother, Windows-like brightness steps

Out of the box macOS uses the `F19Txxxx` backlight curve that WhateverGreen ships, which is strongly exponential: the middle step is only ~8 % of the panel's PWM and the last three steps jump from 37 % to 100 %. This EFI replaces it with a linear curve (like Windows) through `applbkl-name` / `applbkl-data` on the iGPU:

| Step | 0 | 1 | 4 | 8 | 12 | 16 |
|---|---|---|---|---|---|---|
| WhateverGreen default | off | 1 % | 2 % | 8 % | 27 % | 100 % |
| This EFI | 0.5 % | 1 % | 21 % | 47 % | 74 % | 100 % |

Level 0 is kept at ~0.5 % instead of fully off, because switching the backlight back on from 0 flashed the panel for a moment.

Backlight smoother: `backlight-smoother-steps` = 8, `backlight-smoother-interval` = 3 ms (fast enough to follow quick key presses), `backlight-smoother-lowerbound` = `0x400` (the old `0x4000` merged the lowest steps into one).

For finer control use **Option + Shift + Fn+↑/↓** (64 steps) or the Display slider in the menu bar.

### Battery % glitch (`SSDT-BATFIX`)

Without this, macOS sometimes showed **1 %** for up to a minute right after plugging or unplugging the charger, while the battery was really at 80–90 %.

The MSI `_BST` computes remaining capacity as `MRC × OSC ÷ MFC`. `OSC` (EC `0xBC/0xBD`) is a copy of the full-charge capacity that only `_BIF` (`UPBI`) writes, and the EC sometimes clears it on an AC change. Windows re-reads `_BIF` after the EC's `Notify(BAT1, 0x81)`; macOS keeps the 0 mAh reading until its next poll.

Under macOS only, the SSDT:

- refills `OSC` with the firmware's own `UPBI` when it reads 0,
- returns the last good status / capacity when the EC briefly reports 0 (in `_BST` and `_BIF`).

ACPI patches (Table `DSDT`, Count 1): `_BST → XBST` (`141B5F42535400 → 141B5842535400`) and `_BIF → XBIF` (`14275F42494600 → 14275842494600`). The byte patterns include the method length, so check them against your own DSDT if your BIOS differs.

Decompiled sources for all three SSDTs are in `ACPI-src/`.

### Optional: GTX 1650 Ti with the NullMoth driver (experimental)

Tested with NullMoth driver **3.4.1** / 1401 app on macOS 26.7.3 (first set up with 3.2). It works as a **headless Metal 4 GPU**: Intel keeps the screen, apps that choose the NVIDIA card render on it and macOS copies the frames to the Intel display.

- Geekbench 7 Metal: **33 897** on the GTX 1650 Ti vs **4 670** on the UHD 630
- Vulkan games (MoltenVK) pick the NVIDIA card by themselves: SuperTuxKart with `--render-driver=vulkan` ~70 % NVIDIA load, Dota 2 (Vulkan) ~80 % load and 80–100 FPS
- Plain Metal / OpenGL apps (Chrome, Photoshop, most Mac games) still use the Intel GPU – the default GPU is the one that drives the display, and there is no way to change that on a muxless laptop

What I had to do on top of 1401:

1. Disable `SSDT-Disable_GPU_PEG0` in `ACPI → Add`, otherwise 1401 sees no NVIDIA card.
2. Install the driver with 1401 (it adds its own boot-args, AMFIPass, SIP `0x0A43`, an `IONDRVSupport` block and two boot-picker entries).
3. Add **`applbkl=1`** to boot-args – with the dGPU visible on PCI, WhateverGreen turns its backlight patches off and the brightness slider/keys disappear (same as NullMoth issue #538).
4. Remove `nvfb=1 nvfbheads=4 gfxrst=4` from boot-args. The dGPU has no outputs on this laptop, and `gfxrst=4` drew the boot logo 8 times. **1401 puts them back on every driver update**, so check boot-args after each update, before you restart.
5. Vulkan games crashed with `NullMoth: heap newBufferWithLength ... FAILED` (small 256 MB BAR1). Fix: set `MVK_CONFIG_USE_MTLHEAP=0` for all apps with the LaunchAgent in `Extras/moltenvk-noheap.plist` (copy to `~/Library/LaunchAgents/` and log out/in).
6. **Code signing back on (3.3+):** after the first restart with the driver, 1401 shows *Security: one step left* → **Switch code signing on**. It removes `amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0` and turns AMFIPass off; NMTrust lets only the driver's own files load. Works fine here (Messages, Dota 2, brightness, HDMI, fans all OK).

Final boot-args on my machine:

```
debug=0x100 keepsyms=1 -igfxblr nvaccel=1 -nvkmsnosmooth applbkl=1 nvrtd3=1 nvrtd3res=\_SB.PCI0.PEG0.PEGP
```

`nvrtd3=1 nvrtd3res=\_SB.PCI0.PEG0.PEGP` (idle power-off) is accepted (`RTD3 armed`) but never fires yet: every Metal process (Dock, Terminal, …) opens an "other kind" client that keeps the GPU awake. Tracked in NullMoth issue [#672](https://github.com/nullmoth/nvidia-macos-driver/issues/672).

## Notes

- Boot-args include `-v debug=0x100 keepsyms=1` (verbose). Remove `-v` for a graphical boot (Cmd+V in the OpenCore picker gives verbose for one boot).
- The USB map (`UTBMap.kext`) is made for this exact model; re-map with [USBToolBox](https://github.com/USBToolBox/tool) if your ports differ.
- Keep a copy of a working EFI on a USB stick before driver updates. After a reboot the internal EFI can show up as `disk0s1` or `disk1s1`, so check which one has `EFI/OC` before copying.
- Built with [OpCore Simplify](https://github.com/lzhoang2801/OpCore-Simplify) as a base, then hand-tuned.

## Credits

[Acidanthera](https://github.com/acidanthera) (OpenCore, Lilu, WhateverGreen, VirtualSMC, AppleALC), [OpenIntelWireless](https://github.com/OpenIntelWireless), [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [USBToolBox](https://github.com/USBToolBox), [msi-ec](https://github.com/BeardOverflow/msi-ec), [NullMoth](https://github.com/nullmoth/nvidia-macos-driver), [Dortania guides](https://dortania.github.io).

---

🇱🇹 Lietuviškai: OpenCore EFI MSI GF63 Thin 10SCSR nešiojamajam (macOS Tahoe). Veikia HDMI per Intel grafiką, Fn+F7 ventiliatorių režimai ir ryškumo klavišai, o pasirinktinai ir GTX 1650 Ti per NullMoth tvarkyklę. Prieš naudodami būtinai susigeneruokite savo SMBIOS serijos numerį.
