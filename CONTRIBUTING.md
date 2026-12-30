# Contributing to TouchBar Studio

Thank you for your interest in contributing to **TouchBar Studio**! Whether you're reporting a bug, adding a new Touch Bar widget, improving macOS compatibility, or refining the visual editor, contributions are very welcome.

## Development Setup

### Prerequisites
- macOS 14.0+ (macOS with physical Touch Bar recommended for full hardware testing; the Studio Editor can be tested on any Mac)
- Xcode Command Line Tools (`xcode-select --install`) with Swift 5.9+ / Swift 6

### Building & Running Locally

```bash
# Build TouchBarStudio.app
make build

# Build and launch with the Studio Editor open
make run

# Regenerate Assets/AppIcon.icns from scripts/generate_icon.swift
make icon

# Create a distributable .dmg image
make dmg
```

## Architecture Overview

TouchBar Studio intentionally keeps a **zero-dependency, pure Swift** codebase with strict separation between the background Touch Bar daemon and the on-demand SwiftUI editor:

| File | Responsibility |
| :--- | :--- |
| `Sources/TouchBarPrivate.h` | Minimal Objective-C declarations for `NSTouchBar` system modal & Control Strip tray selectors |
| `Sources/NativeBridges.swift` | Dynamic `dlopen`/`dlsym` bridges (`DFRFoundation`, `DisplayServices`, `login`), zero-subprocess Mach/BSD/IOKit telemetry, CoreAudio volume/mute, and Quick Actions |
| `Sources/LayoutConfig.swift` | Codable data models (`WidgetKind`, `WidgetItem`, `LayoutConfigData`), auto-fit width solver, JSON persistence, and LaunchAgent management |
| `Sources/MediaController.swift` | Now Playing detection (`MediaRemote` + AppleScript + window title fallbacks) and global transport key synthesis |
| `Sources/TouchBarCanvas.swift` | Single full-width AppKit host (`TouchBarCanvasView`), CoreGraphics micro-charts, and all 10 live Touch Bar widgets |
| `Sources/TouchBarManager.swift` | System modal presentation lifecycle, sleep/unlock recovery observers, and demand-driven coalesced polling timer |
| `Sources/StudioEditorView.swift` | SwiftUI visual drag-and-drop editor, 1:1 WYSIWYG hardware bezel preview, widget library, and inspector |
| `Sources/AppDelegate.swift` | Menu bar status item, native macOS main menu, and zero-leak editor window teardown |

## How to Add a New Widget

1. **Register the widget kind** in `Sources/LayoutConfig.swift`:
   - Add a new case to `WidgetKind` with its `title`, `symbol`, `category`, `accentHex`, `defaultWidth`, `minWidth`, and `maxWidth`.
   - Add any configurable properties to `WidgetItem` (with default values so older `config.json` files decode cleanly).
2. **Implement the Touch Bar view** in `Sources/TouchBarCanvas.swift`:
   - Create an `NSView` (or `NSButton`) subclass conforming to `LiveTouchWidget`.
   - Style it with `OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)` so it automatically adapts to Bento, HUD, and Minimal themes.
   - Wire it inside `TouchBarCanvasView.makeView(...)`.
3. **Add editor preview & inspector controls** in `Sources/StudioEditorView.swift`:
   - Add a WYSIWYG miniature preview case in `HardwareWidgetPreviewChip`.
   - Add any widget-specific settings in `widgetInspectorContent`.
4. **Verify zero-warning compilation**:
   ```bash
   make build
   ```

## Pull Request Guidelines

- Keep background CPU and memory usage minimal — avoid spawning subprocesses on high-frequency timers.
- Make sure `make build` completes with **zero compiler warnings**.
- Update `CHANGELOG.md` and `README.md` / `README_CN.md` if adding user-facing features.
