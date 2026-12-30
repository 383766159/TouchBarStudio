<div align="center">

<img src="Assets/AppIcon-1024.png" width="128" height="128" alt="TouchBar Studio App Icon" />

# TouchBar Studio

**High-Density macOS Touch Bar Status Bar & WYSIWYG Visual Layout Studio**

Turn your MacBook Pro's OLED Touch Bar into an ultra-dense, zero-clutter live telemetry dashboard, media deck, and hardware control strip — built in pure Swift with a drag-and-drop macOS visual editor and ultra-low background footprint.

[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://github.com/383766159/TouchBarStudio)
[![Swift](https://img.shields.io/badge/Swift-5.9%20%2F%206-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-3B82F6?style=flat-square)](LICENSE)
[![Build](https://github.com/383766159/TouchBarStudio/actions/workflows/build.yml/badge.svg)](https://github.com/383766159/TouchBarStudio/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/383766159/TouchBarStudio?style=flat-square&color=22C55E)](https://github.com/383766159/TouchBarStudio/releases)

[English](README.md) · [简体中文](README_CN.md)

</div>

---

## Preview

### WYSIWYG Visual Layout Studio

Drag-and-drop widget ordering, live density utilization bar, instant preset switching, per-widget inspector, custom presets, and JSON import/export — every edit syncs to the physical Touch Bar in milliseconds without restarting.

<p align="center">
  <img src="Assets/screenshots/studio-editor.png" width="900" alt="TouchBar Studio Visual Editor" />
</p>

### Three Built-in OLED Visual Styles

<p align="center">
  <img src="Assets/screenshots/touchbar-styles.jpg" width="900" alt="TouchBar Studio Visual Styles Comparison" />
</p>

| Visual Theme | Aesthetic | Best For |
| :--- | :--- | :--- |
| **Bento Capsule** *(Default)* | Graphite micro-bordered pills (`#1D1E22` + hairline rim) with tight `5 pt` gaps | Balanced hierarchy and highest glanceable density |
| **Seamless HUD** | Continuous dark glass strip separated by `1 px` hairlines (`0 pt` gap) | Native instrument-cluster minimalism |
| **Minimal OLED** | Pure `#000000` canvas fused directly into the Touch Bar glass | Ultra-stealth OLED contrast |

---

## Why TouchBar Studio?

Most Touch Bar utilities either rely on Electron/WebViews (burning hundreds of megabytes of RAM), leave large dead black gaps via stock `NSTouchBar` flexible spacing, or require hand-editing JSON files just to move a button.

**TouchBar Studio** solves all three from the ground up:

1. **Single Full-Width Canvas Engine (`1004–1085 × 30 pt`)**
   Instead of letting `NSTouchBar` insert uncontrollable gaps between items, TouchBar Studio mounts a single full-width AppKit host (`TouchBarCanvasView`) with its own elastic width solver. Widgets fill **97%–100%** of the OLED strip cleanly with pixel-precise `0–10 pt` spacing.
2. **Micro-Telemetry Built with CoreGraphics**
   `30 pt` of vertical space is enough for real data visualization: live 24-sample CPU sparkline, memory progress bar, stacked dual-line network throughput (`↓ / ↑`), and live battery wattage (`W`) via `IOKit` — **zero subprocesses spawned**.
3. **True Zero-Leak Dual Architecture**
   The visual editor is built with **SwiftUI**, while the physical Touch Bar runs on **pure AppKit**. The moment you close the editor window, `AppDelegate` destroys the SwiftUI hosting controller, frees the window backing store, and returns to `.accessory` menu bar mode (~0.6% steady-state CPU).

---

## Widget Catalog (10 Built-in Widgets)

| Category | Widget | Highlights & Interactions |
| :--- | :--- | :--- |
| **System Telemetry** | **System Monitor** | CPU % + 24-sample rolling sparkline, Memory % + meter bar, dual-line real-time Net Speed (`↓` / `↑`). Tap to open Activity Monitor. |
| **System Telemetry** | **Battery & Power** | Charge percentage, dynamic status icon, and live charging/discharging wattage (`W`) via `AppleSmartBattery` IORegistry. |
| **Media & Hardware** | **Now Playing** | Track & artist from Apple Music, Spotify, NetEase, QQ Music, YesPlayMusic, LX Music (`MediaRemote` + smart fallbacks) with `⏮ ⏯ ⏭` transport controls. Tap title to focus player. |
| **Media & Hardware** | **Volume Slider** | Direct-touch horizontal scrubbing via native `CoreAudio`. Tap speaker icon to mute/unmute. |
| **Media & Hardware** | **Brightness Slider** | Direct-touch screen brightness scrubbing via native `DisplayServices`. Tap sun icon for quick toggle. |
| **Productivity** | **Quick Actions** | Customizable button cluster: Screenshot (Clipboard / Desktop / System UI), Mute, Do Not Disturb, Instant Lock Screen (`SACLockScreenImmediate`), Dark Mode toggle, Display Sleep. |
| **Productivity** | **App Dock** | Pin your favorite macOS apps with live running-app indicator dots. One tap to launch or switch. |
| **Productivity** | **Date & Clock** | Configurable date (`MM/dd`), weekday, and seconds (`:ss`). Tap directly on the Touch Bar to toggle seconds on the fly. |
| **Productivity** | **Shell Script** | Run any custom `zsh` command on a configurable interval (`2–120 s`) and render its output live (weather, stocks, build status, Pomodoro, etc.). Tap to force refresh. |
| **Layout** | **Flexible Spacer** | Optional manual grouping spacer when Auto-Fit is disabled. |

---

## Installation

### Option 1: Download Pre-built Release (Recommended)

1. Download the latest `TouchBarStudio-v2.0.0-arm64.dmg` from the [Releases](https://github.com/383766159/TouchBarStudio/releases) page.
2. Drag **TouchBar Studio.app** into `/Applications`.
3. Because the binary is ad-hoc signed (no paid Apple Developer notarization), remove the quarantine flag once on first launch:
   ```bash
   xattr -cr /Applications/TouchBarStudio.app
   ```
4. Open **TouchBar Studio** from `/Applications`.

### Option 2: Build from Source

Requires **macOS 14.0+** and **Xcode Command Line Tools** (`xcode-select --install`). Zero external packages or CocoaPods needed.

```bash
git clone https://github.com/383766159/TouchBarStudio.git
cd TouchBarStudio

# Build and run interactively (opens the Studio Editor)
make run

# Or build and install directly to /Applications
make install

# Package a distributable .dmg installer
make dmg
```

---

## Configuration & CLI Options

- **Persistent config path**: `~/Library/Application Support/TouchBarStudio/config.json`
- **Launch at Login**: Managed via `~/Library/LaunchAgents/com.serein.touchbarstudio.plist` using `--background` so it starts silently in the menu bar without popping up the editor window.
- **Import / Export**: Share or back up layouts directly from **Global & Presets → Export / Import Config**.
- **CLI Flags**:
  - `--background` — Start silently in the menu bar without opening the editor window.
  - `--snapshot <path.png>` — Render a crisp 2× Retina screenshot of the Studio Editor window and exit.

---

## Architecture

```text
TouchBarStudio/
├── Assets/
│   ├── AppIcon-1024.png          # Master 1024×1024 HIG squircle icon
│   ├── AppIcon.icns              # Compiled macOS multi-resolution icon bundle
│   └── screenshots/              # Retina editor & style preview screenshots
├── Sources/
│   ├── TouchBarPrivate.h         # Private NSTouchBar modal & Control Strip selectors
│   ├── NativeBridges.swift       # Dynamic private framework bridges, Mach/IOKit telemetry, CoreAudio
│   ├── LayoutConfig.swift        # Codable models, Auto-Fit solver, presets & persistence
│   ├── MediaController.swift     # MediaRemote + AppleScript + window-title Now Playing engine
│   ├── TouchBarCanvas.swift      # Single full-width AppKit canvas, CoreGraphics charts & 10 widgets
│   ├── TouchBarManager.swift     # Modal lifecycle, sleep/unlock recovery, demand-driven timer
│   ├── StudioEditorView.swift    # SwiftUI WYSIWYG layout editor & inspector
│   ├── AppDelegate.swift         # Menu bar status item, native main menu, zero-leak window cleanup
│   └── main.swift                # AppKit entry point
├── scripts/
│   ├── generate_icon.swift       # Reproducible CoreGraphics vector macOS icon generator
│   ├── make_icns.sh              # Multi-size sips + iconutil .icns compiler
│   ├── build.sh                  # Zero-warning swiftc build + Info.plist + codesign
│   └── package_dmg.sh            # UDZO DMG packager
└── Makefile
```

### Runtime Performance (Measured on Apple M1 MacBook Pro)

| Metric | Editor Window Open | Background Daemon (Window Closed) |
| :--- | :---: | :---: |
| **Steady-state CPU** | ~0.6% | < 0.5% |
| **Physical Memory** | ~50 MB | Minimal pure-AppKit footprint |
| **Subprocesses (Telemetry)** | 0 | 0 |
| **Sync Latency** | Instant (in-process) | Instant |

---

## FAQ & System Notes

- **Why does TouchBar Studio disappear on password prompts or Touch ID dialogs?**
  macOS intentionally revokes third-party Touch Bar control during secure input, Touch ID, and lock screens. TouchBar Studio automatically reasserts itself upon unlock and wake via `NSWorkspace` and distributed screen-unlock notifications (you can also press `⌘R` / **Reassert Touch Bar** in the menu bar).
- **How do I toggle Do Not Disturb with one tap?**
  macOS restricts private `DoNotDisturb` write entitlements for third-party apps. Create a 1-step Apple Shortcut named `Toggle DND` (or `切换勿扰`) that toggles Focus, and TouchBar Studio will execute it automatically when you tap the moon icon; otherwise, tapping opens Focus Settings.
- **Compatibility**: Tested on Apple Silicon MacBook Pro (`MacBookPro17,1`, M1) running macOS 14–27. Compatible with Intel and Apple Silicon Touch Bar MacBook Pros.

---

## Roadmap

- [ ] Multi-profile automatic switching by frontmost application (e.g., Xcode / VS Code / Browser layouts)
- [ ] Album artwork thumbnail rendering inside Now Playing widget
- [ ] Touch Bar swipe gestures (two-finger swipe for brightness/volume anywhere on the bar)
- [ ] English / Chinese localization toggle inside the Studio Editor UI

---

## Contributing

Contributions, bug reports, and new widget ideas are warmly welcomed! See [CONTRIBUTING.md](CONTRIBUTING.md) for the local build setup and a step-by-step guide to adding custom Touch Bar widgets.

## License

Released under the [MIT License](LICENSE).
