# Mac管家 (MacButler)

[English] | [中文](README.md)

A macOS desktop monitoring and phone-connection tool for **Alienware gaming laptops and other Intel Hackintosh builds**. Native SwiftUI; hardware metrics read primarily through public macOS channels.

![version](https://img.shields.io/badge/version-2.3.294-green)
![macOS](https://img.shields.io/badge/macOS-13.0+-9cf)
![arch](https://img.shields.io/badge/arch-x86__64-blue)
![UI](https://img.shields.io/badge/UI-SwiftUI-orange)

![Mac管家 · Overview](overview.png)

## Features

### 🖥 System Monitor

A single screen summarizing the live state of the whole machine, with every core metric available in detail:

- **CPU**: temperature, load, frequency, power, with live curves and history.
- **GPU**: utilization, temperature, VRAM, power (depends on the corresponding public driver channel).
- **Memory / Disk**: memory usage and swap, disk capacity and free space.
- **Battery**: charge level, health, cycle count, and power source.
- **Fans**: CPU / GPU dual-channel speeds.
- **System load**: 16-thread kernel counters, load average, and thermal-pressure assessment.
- Process ranking, network rate, and custom menu-bar indicators.

![Live Monitor](monitor.png)

### 📱 Phone Connection

Connect your phone directly to the Mac for screen mirroring, file transfer, and shared clipboard:

- **Mirroring**: wired USB or wireless Wi-Fi, with independent mirroring windows that can be opened multiple times.
- **Desktop mode**: a DeX-style virtual desktop to operate the phone interface on the Mac.
- **Transfer**: two-way photo and file transfer, clipboard sync and history.
- **Capture**: screenshots, copy, recording, and using the phone as a camera.
- **Open**: direct access to apps, photos, files, and windows.

![Phone Connection](quickshare.png)

### 🎮 Alienware-Specific Tuning

The following are tuned for Alienware models (e.g. m15 R6 / i7-11800H + RTX 30 series) and apply according to the local hardware and driver capabilities:

- **Lighting (AlienFX)**: lighting zones and brightness adjustment.
- **Performance mode**: five levels — Silent / Quiet / Balanced / Performance / Max — linked to fan curves and power policy.
- **Fan EC curve**: EC-level fan curves and manual speed levels.
- **Discrete GPU private telemetry**: reading private statistic fields of NVIDIA discrete GPUs.

### 🛠 Maintenance & Settings

- **One-click diagnosis**: checks hardware and driver status and provides actionable repair suggestions.
- **Network repair**: detects network and driver status with one-click switching.
- **Cleanup & management**: cache / thumbnail cleanup, app management, backup center.
- **Control panel**: preferences for menu-bar indicators, appearance, and sampling interval.
- **Feedback**: submit GitHub Issues from the app, or export a local report bundle.

## Compatibility

Validated on **Alienware production machines** (e.g. m15 R6 / i7-11800H + RTX 30 series).

- ✅ **General features** (CPU / memory / disk / battery / load / network monitoring, and phone connection): usable directly on other Intel Hackintosh models.
- 🟡 **Alienware-specific features** (AlienFX lighting, performance mode, fan EC curve, discrete GPU private telemetry, etc.): targeted at Alienware machines and shown according to local hardware and driver capabilities; unsupported items are marked in the UI with the reason they are unavailable.
- ⛔ **Not supported**: Apple Silicon (M-series) and features exclusive to genuine Apple machines. The bundled kernel extensions / power stubs are x86_64 and cannot run on Apple Silicon.

> Data note: GPU utilization, VRAM, and encode/decode metrics depend on the corresponding public driver channel; when the channel is unavailable, no placeholder values are shown — the diagnosis page marks the metric as "unavailable".

## Installation

1. Download the latest `MacButler-<version>.dmg` from [Releases](https://github.com/yimaochem/MacButler/releases).
2. Open the DMG and drag `Mac管家.app` into your Applications folder.
3. If Gatekeeper blocks the app on first launch: right-click the app → Open → Open again. The package is developer self-signed and not notarized.
4. Some features (manual fan levels, network switching, etc.) request local authorization on first use, with the rules limited to the corresponding commands only.

## Feedback & Updates

- **Feedback channel**: in-app via "Settings → Feedback". Click "Report on GitHub" to file an Issue directly (title and description are pre-filled), or "Save report" to generate a report bundle locally.
- **Updates**: the app checks GitHub Releases on launch; when a mandatory update exists, you must update to the new version before continuing. If the network is offline or no update is found, the app is not locked out.

## Disclaimer

This tool is intended for hardware monitoring and device connection in a Hackintosh environment. For writes that touch low-level hardware (fan / EC / driver), the app states the required permissions and impact in the UI. Please use it according to your local hardware; the author is not responsible for system issues caused by low-level operations.
