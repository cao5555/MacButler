# Mac管家 (MacButler)

English | [简体中文](README.md)

MacButler is a macOS system management tool for Hackintosh builds and genuine Apple Macs (Intel Mac / Apple Silicon). It started with deep adaptation and real-hardware validation on Alienware laptops, covering performance modes, fan control, keyboard lighting, driver management and advanced system features.

We are gradually extending support to more models. Hardware such as fans, keyboard backlight, sensors, Wi-Fi cards and GPUs varies by brand and model, so feature availability depends on the machine and driver environment; adapted features report their real status, and unsupported features are never disguised as available. Feedback with device details and test results from other models is welcome to help improve compatibility.

![version](https://img.shields.io/badge/version-2.3.328-green)
![macOS](https://img.shields.io/badge/macOS-13.0+-9cf)
![arch](https://img.shields.io/badge/arch-universal%20x86__64%20%2B%20arm64-blue)
![UI](https://img.shields.io/badge/UI-SwiftUI-orange)

![MacButler · System Overview](docs/images/overview.png)

> The sidebar is grouped into **Monitor / Tune / Maintain / System**, with 14 pages in total; any page you do not need can be hidden with one click after unlocking the sidebar from the top-right lock button. All screenshots are taken from the light theme on real hardware (1200×826).

## What's new in 2.3.328

- **Force-update dialog redesign**: the title now reads "Update to the latest version", with a new "Choose how to update" pair of cards — **GitHub repository update** (GitHub cat icon, recommended, auto-downloads the DMG and verifies SHA-256) and **QQ group download** (QQ penguin icon, group 721157317, jumps straight to the official QQ group chat to download from group files); the footer now says "Complete the update before continuing".
- **Phone Link Wi‑Fi local network permission fix**: `Info.plist` now declares `NSLocalNetworkUsageDescription` and `NSBonjourServices` (`_adb._tcp`, `_adb-tls-connect._tcp`, `_adb-tls-pairing._tcp`, `_http._tcp`), fixing macOS 15+ / 26 blocking mDNS and LAN adb so USB worked while Wi‑Fi failed; allow Local Network access on first use after upgrading.
- **Phone Wi‑Fi IP / connection fallbacks**: phone IP lookup now falls back from `wlan0` to `ip route get` `src` and all `ip -4 addr` entries; when wired `tcpip 5555` fails, mDNS / last address / LAN scan are still tried; failure hints now mention Xiaomi/Redmi "USB debugging (Security settings)" and Local Network permission.
- **Genuine Mac + OCLP platform fix**: Apple T1 (USB `05AC:8600`) is detected so OpenCore-equipped genuine Macs stay "White Mac · Intel" and no longer show Hackintosh-only "Load fan driver / Write EFI injection" entries; added `MacBookPro13,3 → MacBook Pro 15-inch, 2016` model identification.
- **AMD Radeon Pro 460 support**: Pro 450/455/460 are recognized as legacy Mac AMDRadeonX4000 drivers (no more "Unknown model, awaiting adaptation" or false pending-reboot notice on OCLP 4.0.8 drivers).
- **Left/right dual-fan naming**: `F0ID` / `F1ID` are decoded so the two system fans are labelled "Left fan / Right fan"; read-only wording now says `F*Tg` is writable but the `F*Md` mode key is missing.
- **Diagnostics**: `16-网络与驱动状态.txt` adds a read-only Phone Link section (permission declarations, adb devices, mDNS endpoints; serials redacted); all 8 unit-test groups / 244 checks pass.
- **Previous 2.3.326**: Dell Inspiron 15-5568 read-only profile, F0–F6 fan capture, SMCSuperIO chip identification.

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
- Wired requires allowing USB debugging on the phone; wireless requires the same Wi-Fi and completed pairing. With no device attached, buttons stay available and honestly say "Not connected".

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