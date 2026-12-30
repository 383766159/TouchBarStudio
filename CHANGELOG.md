# Changelog

All notable changes to **TouchBar Studio** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-12-30

### Added
- **Single Full-Width Touch Bar Canvas Engine (`TouchBarCanvasView`)**: Eliminates default `NSTouchBar` dead black gaps with a 1085 × 30 pt elastic layout engine achieving 95%–100% OLED utilization.
- **WYSIWYG Visual Layout Studio (`StudioEditorView`)**: Dark obsidian macOS editor featuring a 1:1 hardware bezel preview stage, drag-and-drop widget reordering, live density meter, widget library, and real-time property inspector.
- **3 Built-in Visual Themes**: `Bento Capsule`, `Seamless HUD`, and `Minimal OLED`.
- **4 Out-of-the-Box Presets + Custom Saved Presets**: Bento All-in-One, Seamless HUD Dashboard, Productivity Dock, and Hardware Control, plus user-saved named presets.
- **10 Modular Touch Bar Widgets**:
  - Quick Actions (Screenshot, Mute, Do Not Disturb, Lock Screen, Dark Mode, Display Sleep)
  - Now Playing (Apple Music, Spotify, NetEase, QQ Music, YesPlayMusic, LX Music + global media controls)
  - Micro-Telemetry (CPU with 24-sample CoreGraphics sparkline, Memory with progress bar, dual-line real-time network speed)
  - Battery & Live Power Draw (`%` + real-time Watts via `IOKit`)
  - Direct-Touch Volume Slider (CoreAudio + tactile thumb indicator)
  - Direct-Touch Brightness Slider (`DisplayServices` + tactile thumb indicator)
  - App Dock with live running-app indicator dots
  - Configurable Clock (Date / Weekday / Seconds, tap to toggle seconds)
  - Custom Shell Script Widget (periodic `zsh` command runner)
  - Flexible Spacer
- **Configuration Import / Export & Reset**: Share or back up layouts as formatted JSON files.
- **Vector-Generated macOS App Icon & Custom Menu Bar Template Icon**: Apple HIG-compliant squircle `.icns` generated reproducibly via CoreGraphics (`scripts/generate_icon.swift`).
- **Low-Memory Background Architecture**: Closing the SwiftUI editor window immediately releases the hosting controller and switches the app to `.accessory` mode, running pure AppKit in the background (~0.6% CPU).
- **DMG Packaging & GitHub Actions CI**: One-command `make dmg` installer creation and automated macOS build verification.

## [1.0.0] - 2026-12-30

### Added
- Initial `TouchStatusBar` prototype verifying global Touch Bar system modal takeover (`DFRFoundation`) on Apple Silicon MacBook Pro (macOS 14+ / macOS 27).
- Basic system monitoring (CPU, Memory, Network), Quick Actions, Now Playing, and Clock widgets.
