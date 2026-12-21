<div align="center">

![MacButler banner](docs/images/banner.png)

# MacButler

**A macOS system management and hardware control toolkit for Hackintosh and genuine Macs (Intel / Apple Silicon)**

System Monitor · Fan Control · AlienFX Lighting · Driver Manager · Phone Connection

![version](https://img.shields.io/badge/version-2.3.363-green)
![macOS](https://img.shields.io/badge/macOS-13.0+-9cf)
![arch](https://img.shields.io/badge/arch-universal%20x86__64%20%2B%20arm64-blue)
![UI](https://img.shields.io/badge/UI-SwiftUI-orange)
![OpenCore](https://img.shields.io/badge/OpenCore-Hackintosh-777)

[简体中文](README.md) · [Releases](https://github.com/yimaochem/MacButler/releases) · [Issues](https://github.com/yimaochem/MacButler/issues)

[**⬇️ Download 2.3.363**](https://github.com/yimaochem/MacButler/releases/download/v2.3.363/MacButler-2.3.363.dmg) · [Release notes](https://github.com/yimaochem/MacButler/releases/tag/v2.3.363) · [Changelog](CHANGELOG.md) · [QQ group download](https://qm.qq.com/q/ruk08zQTZg)

</div>

---

MacButler brings system monitoring, fan and performance control, AlienFX lighting, driver updates, phone mirroring and advanced system fixes into one app. It started with real-hardware tuning on Alienware laptops and is now available for Intel Hackintosh, genuine Intel Macs and Apple Silicon.

Hardware varies widely across brands and models — fans, keyboard backlights, sensors, Wi-Fi cards, GPUs. Feature availability follows the machine and its driver stack: readings come from real channels, and unsupported items say why instead of pretending to work or filling in fake values. Feedback with device details and diagnostic bundles is welcome to help extend compatibility.

**14** feature pages · **18** model profiles · **x86_64 + arm64** universal binary · full unit test suite passing

> **Install tip**: if Gatekeeper blocks the first launch, right-click `Mac管家.app` → Open. The build is developer self-signed and not notarized. Full steps are in "Installation & first run" below.

## Interface preview

| System Overview | Performance Modes | Lighting Control |
|:---:|:---:|:---:|
| ![System Overview](docs/images/overview.png) | ![Performance Modes](docs/images/performance.png) | ![Lighting Control](docs/images/lighting.png) |
| Whole-machine status at a glance | Five thermal modes with smart auto | AlienFX zone lighting and mouse settings |

> The sidebar is grouped into **Monitor / Tune / Maintain / System**, with 14 pages in total; any page you do not need can be hidden with one click after unlocking the sidebar from the top-right lock button. All screenshots are taken from the light theme on real hardware (1200×826).

## Feature overview

| Group | Feature | What it does |
|---|---|---|
| **Monitor** | **System Overview**<br>**Real-time Monitor**<br>**One-click Diagnosis** | One-screen view of the model, CPU / GPU, fans, battery, disk and sampling-chain status.<br>15-minute temperature curves, live network throughput and process ranking; sampling stops after leaving the page.<br>Read-only check of system, tuning and driver channels, with reasons when a channel is unavailable. |
| **Tune** | **Performance Modes**<br>**Lighting Control**<br>**Control Panel**<br>**Network Repair** | Five thermal modes, smart automatic shifting, and manual / max fan control.<br>AlienFX zones for laptop, keyboard and mouse, brightness, mouse bindings and DPI.<br>Configure the menu-bar item, displayed metrics, ordering and live preview.<br>Cloudflare bandwidth test, read-only network diagnosis and item-by-item reversible fixes. |
| **Maintain** | **Cleanup**<br>**App Management**<br>**Driver Updates**<br>**Backup Center** | Scan system / browser / developer caches and logs, and release file cache.<br>Browse apps by size, reveal or uninstall them, and check available updates.<br>Check and update NullMoth / WhateverXe, and inspect AMD drivers plus NootedRed / NootRX state.<br>Read-only OC-ESP EFI backup, plus folder / APFS container imaging. |
| **System** | **Phone Connection**<br>**Advanced Features**<br>**Settings** | Wired or wireless mirroring and control, desktop mode, screenshots and clipboard.<br>Display, boot, performance and input fixes with current state and rollback guidance.<br>Launch at login, sampling interval, alert thresholds, sidebar customization and diagnostics export. |

## Compatibility at a glance

| Platform / model | Availability | Notes |
|---|---|---|
| **Intel Hackintosh** | General features | CPU / memory / disk / battery / load / network monitoring and Phone Connection are available; validated Alienware models also expose the hackintosh-only features. |
| **Genuine Intel Mac** | General features + native SMC fans | CPU / memory / disk / battery / load / network monitoring and Phone Connection are available; native SMC Macs expose five modes and per-fan manual control (`FS!` / `F*Tg`); more real-hardware reports are welcome. |
| **Apple Silicon** | General features | CPU / memory / disk / battery / load / network monitoring and Phone Connection are available; CPU frequency is not shown. |
| **Alienware series** | General + exclusive | General features are available, plus AlienFX lighting, EC fan curves, discrete-GPU private telemetry and driver updates; baseline model: Alienware m15 R6 (i7-11800H + RTX 30 series). |
| **Other models** | Progressive adaptation | Fan channels are auto-detected (native AppleSMC / Dell SMM / Lenovo Legion EC / NCT6687D / ThinkPad EC / Dell-Alienware EC); adapted models expose five modes or per-fan manual control, while unknown models stay in safe read-only mode and never show invented values. |

> **Data note**: GPU utilization / VRAM / encode-decode metrics depend on the corresponding driver channel and system IOAccelerator statistics. When unavailable, the UI marks "Unavailable / No reading" with the reason instead of showing invented numbers.

## What's new in 2.3.363

- **Lenovo Legion Y7000P 2020H (Hackintosh)**: added to the model catalog so it no longer shows as an unknown model; kext 5.5 accesses the IT8227 EC through the `0x4E/0x4F` port window used by current LenovoLegionLinux and reads back RPM registers 1–6 after writing. If probing fails it stays read-only and reports `LenovoLegionEC-unavailable` instead of falling back to legacy Alienware / MSI channels.
- **Honor MagicBook 14 Pro 2023**: added to the model catalog with its display name; fan control stays read-only for now (the IT5570 write protocol is undocumented and the EC is not written blindly).
- **Monitor · memory card hover popover**: the card keeps its original size; hovering reveals a "Memory specs" popover with DDR generation, rated speed, running speed and channel (single / dual · N×capacity). Any unavailable field shows "Unavailable" instead of 0; the SMBIOS Type17 Configured Memory Clock Speed offset is fixed to `0x20`.
- **Profile isolation & diagnostics**: new models only extend their own profile, and fan parameters / curves of shipped models are locked by the `model_fan_snapshot.json` fixture test; diagnostics bundles add `33-风扇适配.json` with matched profile, channel probe, SMC key evidence and pending checks.
- **Highlights from 2.3.339–2.3.362**:
  - Dell Inspiron 15-5568: Dell SMM five-mode control (low / high / auto) plus per-fan manual control with read-back verification; fixed oversized fonts and ghosting in the menu-bar popover.
  - Genuine Intel Macs: `FS!` bitmask + `F*Tg` unlocks five modes and per-fan manual control with a single narrow sudoers authorization.
  - Desktops: Dell T5810 (four channels) and MSI Z690 (NCT6687D, three channels) share five-mode automatic curves plus per-fan manual control.
  - Lenovo Legion Y7000P 2020H: Lenovo Legion EC upgraded to writable five modes / per-fan manual control (read-back, and the original curve is restored on lease expiry or unload).
  - UI: Apple-style and macOS 26 Liquid Glass theme, Classic / Pink / Black-Blue theme packs, collapsible sidebar and traffic-light alignment, one-screen menu-bar panel; fixed periodic scroll jank on the Driver Update page.
- **Verification**: full unit test suite passes; kext 5.5 builds and signs; release build and DMG checksum verified.

## Feature guide

### Monitor

#### System Overview

![System Overview](docs/images/overview.png)

A one-screen summary of the machine's live state and capability limits.

- **Top model strip**: machine name, CPU, memory, macOS version, integrated / discrete GPU.
- **CPU**: temperature, load, frequency, power, with recent curves, min / max and thermal-pressure status.
- **GPU**: utilization, temperature, core / memory clocks, VRAM and power.
- **Fans / Battery / Disk**: live CPU and GPU fan speeds; charge, power source, health and cycle count; disk used / total and free space.
- **System load**: 16-thread kernel counter bars, load average and memory usage.
- The bottom-left corner shows SMC connection and available capabilities (e.g. "AppleSMC connected · 36/36 capabilities available"); the top status pill reports the whole sampling chain (OK / starting / partially interrupted / unavailable).

> Metrics come from public channels such as SMC, IOReport, NVMe and IOKit. When a driver channel is unavailable the UI shows "Unavailable / No reading" with the reason instead of filling in a fake 0%.

#### Real-time Monitor

![Real-time Monitor](docs/images/monitor.png)

A live panel for sensor curves, network throughput and process usage.

- **Live cards**: CPU temperature / load / frequency / power, memory usage, network throughput (cumulative counters can be reset).
- **Temperature curve**: 15 minutes of history with 1 / 5 / 15-minute trend views.
- **Kernel counters**: 16-thread bars, load average, kernel thermal pressure and memory usage, with no extra driver needed.
- **Process ranking**: sort by CPU / memory.
- 60 seconds after leaving the page, CPU frequency / power sampling stops automatically to save power; the top pill honestly shows "Stopped".

#### One-click Diagnosis

![One-click Diagnosis](docs/images/diagnosis.png)

A read-only probe of whether each data channel works and why not.

- **System self-check**: CPU temperature monitor, app-level monitoring & recording, discrete GPU acceleration (NullMoth), driver updates, Intel iGPU driver updates (WhateverXe), hybrid mode (iGPU + dGPU online together), iGPU hardware decoding (VA Driver), etc.
- **Performance tuning checks**: CPU load / thermal pressure, memory monitoring & cache release, battery health, fan reading, fan curve / manual speed, performance modes, Alienware RGB lighting control, etc.
- **Hardware & drivers**: model / board id, CPU and thread count, memory, OS, GPUs, loaded kernel extensions, SMC key count, refresh rate, current user.
- "Not applicable" means this machine has no matching hardware or uses a native system path (e.g. AMD GPUs do not install NullMoth, no Intel iGPU means no WhateverXe, non-Alienware machines do not enable EC fan control); these items are not treated as abnormal and are not counted as pending work.
- For troubleshooting, click "Export diagnostics" in Settings → Help & Feedback to manually export a redacted bundle; the app no longer shows an anomaly card automatically at launch. This page only reports state and never changes configuration.

### Tune

#### Performance Modes

![Performance Modes](docs/images/performance.png)

Thermal profiles, fan speed control and the automatic mapping table.

- **Five modes**: Silent / Quiet / Balanced / Performance / Max. Each card shows starting duty and approx. RPM, ramp-up temperature and cutoff temperature; the active mode is marked "In use".
- **Smart auto**: follows the hotter of CPU / GPU across the five modes, with 5–6 ℃ hysteresis on downshifts and a two-tick hold to avoid oscillation.
- **Fan speed control**: Auto / Max F1 toggle; live CPU / GPU rpm, max rpm and percentage, and fan driver version.
- **Five-mode table**: temperature bands, duty ranges and the current mode.
- Modes write SMC EC duty and rely on the AlienwareFanEC driver; when unavailable the UI says so. Changes explain their risk first and can return to firmware auto.

#### Lighting Control

![Lighting Control](docs/images/lighting.png)

AlienFX lighting zones and brightness.

- Three device tabs: **Laptop / Keyboard / Mouse**, covering the C-side keyboard, A-side lid (logo, rear light bar) and mouse.
- **Chassis preview**: A / C side switch, zone checkboxes (all zones, power button, Alien head logo, light bar, four keyboard zones, etc.) with per-zone color picking.
- **System lighting / ALIENFX presets / Lighting effect**: Bright / Off / Dim; Color, Pulse, Morph, Breathe, Spectrum, Rainbow Wave, Static Default Blue, etc.; master brightness (0–100%) and duration (low / medium / high); "Current preset" summarizes and can be saved.
- **Mouse tab**: Logo, side wings / wheel bar zones; 7 effects (Rainbow Wave is driven frame-by-frame in software and shows no direction option); key bindings with presets and "Custom shortcut…" recording; five DPI stages, LOD write and calibration, firmware version readout.
- Controls the Alienware lighting controller directly over USB HID with no extra driver; absent devices are honestly reported. Mouse firmware flashing has to be done in AWCC on Windows — on macOS the app only reads the version and does not simulate flashing.

#### Control Panel

![Control Panel](docs/images/controlpanel.png)

Menu-bar icon style and which metrics are displayed.

- **System menu bar** toggle: when on, the status item lives in the top bar and opens the monitoring popover; when off only the main window remains.
- **Displayable metrics**: grouped checkboxes (Processor & System / Fans / Graphics & Bus) including CPU temperature, usage, frequency, power, memory usage, live network speed, disk read speed, etc.
- **Ordering & preview**: drag to reorder in the title-bar preview; style previews live (animated icon / icon + value, etc.).
- Metrics without driver support are listed under "Unconnected sampling channels" with reasons, never with placeholder values.

#### Network Repair

![Network Repair](docs/images/network.png)

Bandwidth test plus network diagnosis and item-by-item reversible fixes.

- **Bandwidth test**: Cloudflare node, 25 MB download / 8 MB upload cap, about 10 seconds per run; reports download / upload Mbps and latency.
- **Read-only diagnosis**: gateway reachability, internet reachability, DNS resolution and current DNS settings, without changing any configuration.
- **Repair actions**: flush DNS cache, renew IP (DHCP), restore DNS to automatic, apply Chinese public DNS (Alibaba + Tencent), restart the Wi-Fi interface; each is confirmed individually and reversible.

### Maintain

#### Cleanup

![Cleanup](docs/images/cleanup.png)

Cache, log and memory cleanup.

- **Memory card**: used / total, available / file cache / swap, pressure state; "Release file cache" and "Refresh".
- **Auto cleanup** toggle: cleans when pressure is low or usage ≥ 70%, at least 10 minutes apart; shows last run time and space freed.
- **Top memory apps**: the top 3 apps by memory usage.
- **Cleanable items**: System junk (user app caches, system caches, user logs, system logs, diagnostic reports, crash reports, Trash, etc.), Browsers, Developer Tools; after scanning, safe items are checked by default and the rest need explicit confirmation. System-level cleanup asks for administrator authorization; emptying Trash is irreversible.

#### App Management

![App Management](docs/images/apps.png)

App size, locating and uninstalling.

- **My Apps / Updates available** tabs; totals installed apps, total size and skipped non-app bundles.
- Search by name or Bundle ID, sort by size / name, refresh.
- Each app offers "Show in Finder" and "Move to Trash"; confirmation notes it can be restored from the Trash.
- **Check for updates** compares versions against GitHub release pages and links updatable apps to official channels; nothing is installed silently in the background.

#### Driver Updates

![Driver Updates](docs/images/drivers.png)

Driver version detection and download.

- **NVIDIA Driver Updates** (NullMoth): installed vs latest version, release date, release notes; check now, open release page; auto-checks every 6 hours.
- **Intel iGPU Driver Updates** (WhateverXe): installed / latest version, graphics component pairing, skip-gputicks patch, hybrid mode state.
- **AMD graphics status**: detects native drivers, NootRX (RX 6700 / 6750) or NootedRed (APU iGPU) requirements by GPU model, showing load and acceleration state; NootedRed offers update checks and NootRX shows injection guidance (never modifies EFI automatically).
- **Driver components**: lists NullMoth kexts and WhateverXe components with versions and load state, plus "loaded n / total".
- Installing requires administrator authorization: compile first, then write, roll back automatically on failure; supports resume and one-click repair of missing components.

#### Backup Center

![Backup Center](docs/images/backup.png)

Boot-partition and system image backups.

- **EFI Boot Partition**: lists only Apple-specific OC-ESP partitions (Windows EFI partitions are never shown or backed up), with re-detect and selection.
- **Backup version**: Standard (green), Experimental (yellow), Version changed (red), written as a tag into the backup; Desktop by default, selectable folder is remembered.
- **Start backup / Mount EFI only**: read-only copy of the EFI directory, then unmounts automatically; to restore, copy the backed-up EFI directory back to the partition root. Mounting / reading needs administrator authorization and never modifies EFI.
- **System & folder image**: pack a folder into a .dmg, or make a block-level image of the whole APFS container; choose Desktop / Documents / Downloads / Pictures / entire home / custom folder and compression format.

### System

#### Phone Connection

![Phone Connection](docs/images/phone.png)

Mirror and control a phone on the Mac, over cable or wireless.

- **Mirror screen**: live mirroring (preview can be paused), device model, wired / wireless state and resolution; click inside = tap phone, click-and-hold = swipe.
- **Cast & connect**: phone mirroring / desktop mode (16:9 virtual desktop); USB / Wi-Fi connect, showing the current Wi-Fi address and port.
- **Screen & quick actions**: cast window, screenshot, copy, record, multiple windows, keep screen awake / window on top; send clipboard, clipboard history, phone as camera, sync clipboard, restart casting.
- **Open & cleanup**: apps, gallery, file manager, window manager shortcuts; restore phone on disconnect and clear photo thumbnails and local cache.
- Wired requires allowing USB debugging on the phone; wireless requires the same Wi-Fi, completed pairing, and Local Network permission for MacButler on first use (Xiaomi / Redmi phones also need "USB debugging (Security settings)" enabled). With no device attached, buttons stay available and honestly say "Not connected".

#### Advanced Features

![Advanced Features](docs/images/advanced.png)

Hands-on fixes — how to fix and how to roll back.

- **Devices & display**: microphone & audio, camera, Wi-Fi network (for swapped Wi-Fi cards, WPA2 only), USB tethering, screen brightness (WMIBki), HiDPI display scaling.
- **Boot & system**: sleep/wake fix, disable phantom display, hybrid-mode fast boot, skip boot log writes, iGPU hardware decoding, hide major OS upgrades (4 toggles, effective after reboot).
- **Performance & input**: memory leak fix (Metal), native keyboard backlight, NVMe optimization, keyboard/trackpad (PS/2 driver).
- Each item shows its current state (driver installed / fixed / applied / enabled / hidden, etc.) and the matching action: reinstall, restart service, rewrite, re-apply, roll back, choose display or toggle. Operations that change the system ask for authorization first and explain rollback; failed status read-backs are reported honestly rather than claiming success.

#### Settings

![Settings](docs/images/settings.png)

Version info, launch at login, sampling and alert thresholds, help & feedback.

- **About**: current version, update check, copy version info, disclaimer.
- **General**: launch at login (starts in the menu bar without opening the main window).
- **Sampling & refresh**: 1 s / 2 s / 3 s / 5 s interval; shows the actual effective refresh interval and sampling state.
- **Alerts**: banner / sound toggles (same rule not repeated within 10 minutes); adjustable thresholds for CPU / GPU / fan / sustained high load / memory / disk, each with a "Try it" button.
- **Help & feedback**: Feedback with two tabs (Send Feedback / Community & Known Issues), manual "Export diagnostics"; also cleans locally cached cross-device timelines, photo thumbnails and transfer history.
- **Sidebar customization**: the top-right lock button toggles edit mode; 5 seconds of inactivity locks automatically.
- Update checks only read GitHub Releases; offline or not-found never blocks startup. All local data stays on this Mac and is not uploaded or shared.

## Compatibility

- ✅ **General features** (CPU / memory / disk / battery / load / network monitoring, and phone connection): usable on Intel Hackintosh, genuine Intel Macs and Apple Silicon. The genuine-Mac branch has not yet been verified on real hardware; feedback with diagnostic bundles is welcome.
- 🟡 **Hackintosh-only features** (AlienFX lighting, Alienware EC curve, discrete GPU private telemetry, driver update, etc.): tuned for Alienware laptops (validation baseline: Alienware m15 R6 / i7-11800H + RTX 30 series); fan control is enabled for the channel detected by the driver (NCT / ThinkPad EC / Dell-Alienware EC). On genuine Macs these entries are hidden or marked "Not applicable".
- 🟡 **Standard SMC fan control on genuine Macs**: genuine Intel Macs and Apple Silicon read/write through standard AppleSMC; requires administrator authorization and may be refused by the system thermal daemon (read-back mismatch hands control back automatically with a notice). CPU frequency is not shown on Apple Silicon.

> **Data note**: GPU utilization / VRAM / encode-decode metrics depend on the corresponding driver channel and system IOAccelerator statistics; when unavailable, the UI marks "Unavailable" or "No reading" with the reason instead of showing invented numbers.

## Installation & first run

1. Download the latest `MacButler-<version>.dmg` from [Releases](https://github.com/yimaochem/MacButler/releases) (verify with `SHA256.txt` on the same page if needed).
2. Open the DMG and drag `Mac管家.app` into your Applications folder.
3. If Gatekeeper blocks the first launch: right-click the app → Open → Open again. The package is developer self-signed and not notarized.
4. Some features (manual fan levels, network changes, driver updates, mounting EFI, etc.) request administrator authorization on first use, restricted to the corresponding commands; mouse key bindings require Accessibility permission.

See [`docs/操作说明书.en.md`](docs/操作说明书.en.md) (English) or [`docs/操作说明书.md`](docs/操作说明书.md) (Chinese) for the full guide.

## Permissions & privacy

- **Local first**: metrics, settings, logs, caches and diagnostic bundles stay on this Mac; nothing is uploaded to a server.
- **Network use**: only three places access the network — update checks and community issues (GitHub), feedback submission (opens Issues after your confirmation), and bandwidth test (Cloudflare). The app keeps working when offline.
- **Bundle redaction**: the home directory becomes `~`, serials / UUIDs / MLB become "redacted", MAC addresses become `xx:xx:...`; the zip is written only to your Desktop, never uploaded or auto-submitted. "Report on GitHub" generates the bundle first and opens an Issue page with pre-filled title / description; you drag in the local zip and submit it yourself.

## Feedback & updates

- **In-app feedback**: Settings → Help & Feedback → Feedback. "Send Feedback" automatically includes diagnostic summary such as model / OS / CPU / GPU / driver / anomaly items; "Community / Known Issues" mirrors GitHub Issues read-only with search and filters.
- **GitHub Issues**: <https://github.com/yimaochem/MacButler/issues>
- **Updates**: checks GitHub Releases on launch; when a newer version is found it notifies you so you can choose to update; a mandatory update blocks use until updated; network failures or no release found never lock you out.

## Disclaimer

This tool is intended for hardware monitoring and device connection in Hackintosh and genuine Mac environments. For writes that touch low-level hardware (fan / EC / driver), the app states the required permissions, impact and rollback in the UI. Please use it according to your local hardware; the author is not responsible for system issues caused by low-level operations.