import AppKit
import Foundation
import Observation

// MARK: - Enums & Widget Config Models

enum BarTheme: String, Codable, CaseIterable, Identifiable {
    case bento
    case hud
    case minimal

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bento: return "Bento 胶囊"
        case .hud: return "无缝 HUD"
        case .minimal: return "极简纯黑"
        }
    }

    var subtitle: String {
        switch self {
        case .bento: return "深灰微描边独立模块"
        case .hud: return "整条玻璃带 · 发丝分割"
        case .minimal: return "纯黑融合 · 极简克制"
        }
    }
}

enum ScreenshotMode: String, Codable, CaseIterable, Identifiable {
    case clipboard
    case desktop
    case systemUI

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clipboard: return "区域截图 → 剪贴板"
        case .desktop: return "区域截图 → 桌面"
        case .systemUI: return "系统截屏工具"
        }
    }
}

enum QuickActionType: String, Codable, CaseIterable, Identifiable {
    case screenshot
    case mute
    case dnd
    case lock
    case darkMode
    case sleepDisplay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .screenshot: return "截图"
        case .mute: return "静音"
        case .dnd: return "勿扰"
        case .lock: return "锁屏"
        case .darkMode: return "深浅色"
        case .sleepDisplay: return "息屏"
        }
    }

    var symbol: String {
        switch self {
        case .screenshot: return "camera.viewfinder"
        case .mute: return "speaker.wave.2.fill"
        case .dnd: return "moon.fill"
        case .lock: return "lock.fill"
        case .darkMode: return "circle.lefthalf.filled"
        case .sleepDisplay: return "display"
        }
    }
}

enum WidgetCategory: String, CaseIterable, Identifiable {
    case telemetry = "系统遥测"
    case media = "媒体与硬件"
    case productivity = "效率与快捷"

    var id: String { rawValue }
}

enum WidgetKind: String, Codable, CaseIterable, Identifiable {
    case quickActions
    case nowPlaying
    case telemetry
    case battery
    case volumeSlider
    case brightnessSlider
    case appDock
    case clock
    case shellScript
    case spacer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quickActions: return "快捷按钮组"
        case .nowPlaying: return "正在播放"
        case .telemetry: return "系统监控"
        case .battery: return "电池与功率"
        case .volumeSlider: return "音量滑块"
        case .brightnessSlider: return "亮度滑块"
        case .appDock: return "常用 App"
        case .clock: return "日期与时间"
        case .shellScript: return "自定义脚本"
        case .spacer: return "弹性留白"
        }
    }

    var symbol: String {
        switch self {
        case .quickActions: return "square.grid.2x2.fill"
        case .nowPlaying: return "music.note"
        case .telemetry: return "waveform.path.ecg"
        case .battery: return "bolt.fill"
        case .volumeSlider: return "speaker.wave.2.fill"
        case .brightnessSlider: return "sun.max.fill"
        case .appDock: return "app.badge.fill"
        case .clock: return "clock.fill"
        case .shellScript: return "terminal.fill"
        case .spacer: return "arrow.left.and.right"
        }
    }

    var category: WidgetCategory {
        switch self {
        case .telemetry, .battery: return .telemetry
        case .nowPlaying, .volumeSlider, .brightnessSlider: return .media
        case .quickActions, .appDock, .clock, .shellScript, .spacer: return .productivity
        }
    }

    var accentHex: String {
        switch self {
        case .quickActions: return "#8B7CFF"
        case .nowPlaying: return "#FF4D79"
        case .telemetry: return "#38D996"
        case .battery: return "#4ADE80"
        case .volumeSlider: return "#38BDF8"
        case .brightnessSlider: return "#FBBF24"
        case .appDock: return "#60A5FA"
        case .clock: return "#E5E7EB"
        case .shellScript: return "#A78BFA"
        case .spacer: return "#71717A"
        }
    }

    var defaultWidth: Double {
        switch self {
        case .quickActions: return 148
        case .nowPlaying: return 270
        case .telemetry: return 256
        case .battery: return 102
        case .volumeSlider: return 126
        case .brightnessSlider: return 126
        case .appDock: return 156
        case .clock: return 134
        case .shellScript: return 124
        case .spacer: return 40
        }
    }

    var minWidth: Double {
        switch self {
        case .quickActions: return 74
        case .nowPlaying: return 160
        case .telemetry: return 140
        case .battery: return 68
        case .volumeSlider: return 88
        case .brightnessSlider: return 88
        case .appDock: return 80
        case .clock: return 86
        case .shellScript: return 70
        case .spacer: return 10
        }
    }

    var maxWidth: Double {
        switch self {
        case .quickActions: return 260
        case .nowPlaying: return 440
        case .telemetry: return 340
        case .battery: return 150
        case .volumeSlider: return 200
        case .brightnessSlider: return 200
        case .appDock: return 280
        case .clock: return 190
        case .shellScript: return 260
        case .spacer: return 240
        }
    }

    var defaultFlexible: Bool {
        switch self {
        case .nowPlaying, .spacer: return true
        default: return false
        }
    }
}

struct WidgetItem: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var kind: WidgetKind
    var width: Double
    var isFlexible: Bool

    // Quick Actions options
    var quickActions: [QuickActionType] = [.screenshot, .mute, .dnd, .lock]
    var safeTapGuard: Bool = true

    // Telemetry options
    var showCPU: Bool = true
    var showCPUSparkline: Bool = true
    var showMemory: Bool = true
    var showMemoryBar: Bool = true
    var showNetwork: Bool = true

    // Battery options
    var showBatteryWatts: Bool = true

    // Clock options
    var showDate: Bool = true
    var showWeekday: Bool = true
    var showSeconds: Bool = false

    // App Dock options
    var appPaths: [String] = WidgetItem.defaultAppPaths()

    // Shell Script options
    var shellLabel: String = "脚本"
    var shellCommand: String = "date '+%H:%M'"
    var shellInterval: Double = 10

    static func makeDefault(_ kind: WidgetKind) -> WidgetItem {
        WidgetItem(
            kind: kind,
            width: kind.defaultWidth,
            isFlexible: kind.defaultFlexible
        )
    }

    init(
        id: UUID = UUID(),
        kind: WidgetKind,
        width: Double,
        isFlexible: Bool
    ) {
        self.id = id
        self.kind = kind
        self.width = width
        self.isFlexible = isFlexible
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try c.decode(WidgetKind.self, forKey: .kind)
        width = try c.decodeIfPresent(Double.self, forKey: .width) ?? kind.defaultWidth
        isFlexible = try c.decodeIfPresent(Bool.self, forKey: .isFlexible) ?? kind.defaultFlexible
        quickActions = try c.decodeIfPresent([QuickActionType].self, forKey: .quickActions) ?? [.screenshot, .mute, .dnd, .lock]
        safeTapGuard = try c.decodeIfPresent(Bool.self, forKey: .safeTapGuard) ?? true
        showCPU = try c.decodeIfPresent(Bool.self, forKey: .showCPU) ?? true
        showCPUSparkline = try c.decodeIfPresent(Bool.self, forKey: .showCPUSparkline) ?? true
        showMemory = try c.decodeIfPresent(Bool.self, forKey: .showMemory) ?? true
        showMemoryBar = try c.decodeIfPresent(Bool.self, forKey: .showMemoryBar) ?? true
        showNetwork = try c.decodeIfPresent(Bool.self, forKey: .showNetwork) ?? true
        showBatteryWatts = try c.decodeIfPresent(Bool.self, forKey: .showBatteryWatts) ?? true
        showDate = try c.decodeIfPresent(Bool.self, forKey: .showDate) ?? true
        showWeekday = try c.decodeIfPresent(Bool.self, forKey: .showWeekday) ?? true
        showSeconds = try c.decodeIfPresent(Bool.self, forKey: .showSeconds) ?? false
        appPaths = try c.decodeIfPresent([String].self, forKey: .appPaths) ?? WidgetItem.defaultAppPaths()
        shellLabel = try c.decodeIfPresent(String.self, forKey: .shellLabel) ?? "脚本"
        shellCommand = try c.decodeIfPresent(String.self, forKey: .shellCommand) ?? "date '+%H:%M'"
        shellInterval = try c.decodeIfPresent(Double.self, forKey: .shellInterval) ?? 10
    }

    static func defaultAppPaths() -> [String] {
        let candidates = [
            "/Applications/Google Chrome.app",
            "/System/Applications/Safari.app",
            "/System/Applications/Utilities/Terminal.app",
            "/Applications/Visual Studio Code.app",
            "/System/Applications/Notes.app",
            "/System/Library/CoreServices/Finder.app",
        ]
        let fm = FileManager.default
        let found = candidates.filter { fm.fileExists(atPath: $0) }
        return Array(found.prefix(4))
    }
}

struct SavedPreset: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var theme: BarTheme
    var spacing: Double
    var cornerRadius: Double
    var autoFitFill: Bool
    var widgets: [WidgetItem]
}

struct LayoutConfigData: Codable, Equatable {
    var isEnabled: Bool = true
    var fullWidth: Bool = true
    var autoFitFill: Bool = true
    var theme: BarTheme = .bento
    var spacing: Double = 5
    var cornerRadius: Double = 6
    var screenshotMode: ScreenshotMode = .clipboard
    var activePresetName: String = "Bento 全能状态栏"
    var widgets: [WidgetItem] = LayoutConfigData.presetBento()
    var customPresets: [SavedPreset] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        fullWidth = try c.decodeIfPresent(Bool.self, forKey: .fullWidth) ?? true
        autoFitFill = try c.decodeIfPresent(Bool.self, forKey: .autoFitFill) ?? true
        theme = try c.decodeIfPresent(BarTheme.self, forKey: .theme) ?? .bento
        spacing = try c.decodeIfPresent(Double.self, forKey: .spacing) ?? 5
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? 6
        screenshotMode = try c.decodeIfPresent(ScreenshotMode.self, forKey: .screenshotMode) ?? .clipboard
        activePresetName = try c.decodeIfPresent(String.self, forKey: .activePresetName) ?? "Bento 全能状态栏"
        widgets = try c.decodeIfPresent([WidgetItem].self, forKey: .widgets) ?? LayoutConfigData.presetBento()
        customPresets = try c.decodeIfPresent([SavedPreset].self, forKey: .customPresets) ?? []
    }

    static func presetBento() -> [WidgetItem] {
        var quick = WidgetItem.makeDefault(.quickActions)
        quick.width = 160
        quick.quickActions = [.screenshot, .mute, .dnd, .lock]
        quick.safeTapGuard = true

        var music = WidgetItem.makeDefault(.nowPlaying)
        music.width = 232
        music.isFlexible = true

        var tele = WidgetItem.makeDefault(.telemetry)
        tele.width = 238
        tele.isFlexible = true

        var bat = WidgetItem.makeDefault(.battery)
        bat.width = 96
        bat.showBatteryWatts = true

        var vol = WidgetItem.makeDefault(.volumeSlider)
        vol.width = 114

        var clock = WidgetItem.makeDefault(.clock)
        clock.width = 128

        return [quick, music, tele, bat, vol, clock]
    }

    static func presetHUD() -> [WidgetItem] {
        var quick = WidgetItem.makeDefault(.quickActions)
        quick.width = 132
        quick.quickActions = [.screenshot, .mute, .dnd, .lock]

        var music = WidgetItem.makeDefault(.nowPlaying)
        music.width = 260
        music.isFlexible = true

        var tele = WidgetItem.makeDefault(.telemetry)
        tele.width = 256
        tele.isFlexible = true

        var bright = WidgetItem.makeDefault(.brightnessSlider)
        bright.width = 114

        var bat = WidgetItem.makeDefault(.battery)
        bat.width = 94

        var clock = WidgetItem.makeDefault(.clock)
        clock.width = 128

        return [quick, music, tele, bright, bat, clock]
    }

    static func presetDock() -> [WidgetItem] {
        var dock = WidgetItem.makeDefault(.appDock)
        dock.width = 148

        var music = WidgetItem.makeDefault(.nowPlaying)
        music.width = 236
        music.isFlexible = true

        var tele = WidgetItem.makeDefault(.telemetry)
        tele.width = 244
        tele.isFlexible = true

        var quick = WidgetItem.makeDefault(.quickActions)
        quick.width = 108
        quick.quickActions = [.screenshot, .mute, .lock]

        var bat = WidgetItem.makeDefault(.battery)
        bat.width = 94

        var clock = WidgetItem.makeDefault(.clock)
        clock.width = 128

        return [dock, music, tele, quick, bat, clock]
    }

    static func presetHardwareControl() -> [WidgetItem] {
        var quick = WidgetItem.makeDefault(.quickActions)
        quick.width = 138
        quick.quickActions = [.screenshot, .mute, .dnd, .lock]

        var bright = WidgetItem.makeDefault(.brightnessSlider)
        bright.width = 140

        var vol = WidgetItem.makeDefault(.volumeSlider)
        vol.width = 140

        var tele = WidgetItem.makeDefault(.telemetry)
        tele.width = 260
        tele.isFlexible = true

        var bat = WidgetItem.makeDefault(.battery)
        bat.width = 96

        var clock = WidgetItem.makeDefault(.clock)
        clock.width = 132

        return [quick, bright, vol, tele, bat, clock]
    }
}

enum BuiltinPreset: String, CaseIterable, Identifiable {
    case bento = "Bento 全能状态栏"
    case hud = "无缝 HUD 仪表盘"
    case dock = "效率 Dock + 状态"
    case hardware = "硬件调节 + 监控"

    var id: String { rawValue }
}

// MARK: - Observable Config Store (Single Source of Truth)

@MainActor
@Observable
final class StudioStore {
    static let shared = StudioStore()

    var config: LayoutConfigData {
        didSet {
            if config != oldValue {
                scheduleSaveAndSync()
            }
        }
    }

    var selectedWidgetID: UUID?

    /// Callback wired to TouchBarManager so every edit syncs immediately to physical Touch Bar
    @ObservationIgnored var onConfigApplied: ((LayoutConfigData) -> Void)?
    @ObservationIgnored private var saveWorkItem: DispatchWorkItem?

    private let configURL: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/TouchBarStudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("config.json")
    }()

    private init() {
        if let data = try? Data(contentsOf: configURL),
           let decoded = try? JSONDecoder().decode(LayoutConfigData.self, from: data),
           !decoded.widgets.isEmpty {
            self.config = decoded
        } else {
            self.config = LayoutConfigData()
        }
        self.selectedWidgetID = self.config.widgets.first?.id
    }

    var targetCanvasWidth: CGFloat {
        let full = NativeBridge.touchBarScreenWidth()
        return config.fullWidth ? full : max(full - 220, 680)
    }

    var effectiveSpacing: CGFloat {
        config.theme == .hud ? 0 : CGFloat(config.spacing)
    }

    var requestedTotalWidth: CGFloat {
        guard !config.widgets.isEmpty else { return 0 }
        let itemsSum = config.widgets.reduce(0.0) { $0 + $1.width }
        let gaps = Double(max(0, config.widgets.count - 1)) * Double(effectiveSpacing)
        return CGFloat(itemsSum + gaps)
    }

    /// Computes final rendered widths for each widget so the bar fills ~97-100% cleanly without dead gaps
    func resolvedWidths(for containerWidth: CGFloat? = nil) -> [UUID: CGFloat] {
        let totalAvail = containerWidth ?? targetCanvasWidth
        let widgets = config.widgets
        guard !widgets.isEmpty else { return [:] }

        let gap = effectiveSpacing
        let totalGaps = CGFloat(max(0, widgets.count - 1)) * gap
        let usable = max(totalAvail - totalGaps, 100)

        var widths = widgets.map { CGFloat($0.width) }
        let sum = widths.reduce(0, +)

        if sum > usable {
            // Proportionally shrink down respecting minWidth
            let overflow = sum - usable
            let shrinkable = widgets.enumerated().map { idx, w in
                max(0, widths[idx] - CGFloat(w.kind.minWidth))
            }
            let totalShrinkable = shrinkable.reduce(0, +)
            if totalShrinkable > 0 {
                let ratio = min(1.0, overflow / totalShrinkable)
                for idx in widths.indices {
                    widths[idx] -= shrinkable[idx] * ratio
                }
            } else {
                let scale = usable / max(sum, 1)
                for idx in widths.indices {
                    widths[idx] *= scale
                }
            }
        } else if config.autoFitFill && sum < usable {
            let extra = usable - sum
            let flexIndices = widgets.indices.filter { widgets[$0].isFlexible }
            if !flexIndices.isEmpty {
                let share = extra / CGFloat(flexIndices.count)
                for idx in flexIndices {
                    widths[idx] += share
                }
            } else {
                // Distribute gently across all widgets if none marked flexible
                let share = extra / CGFloat(widgets.count)
                for idx in widths.indices {
                    widths[idx] += share
                }
            }
        }

        var map: [UUID: CGFloat] = [:]
        for (idx, w) in widgets.enumerated() {
            map[w.id] = floor(widths[idx])
        }
        return map
    }

    func applyPreset(_ preset: BuiltinPreset) {
        switch preset {
        case .bento:
            config.theme = .bento
            config.spacing = 5
            config.cornerRadius = 6
            config.autoFitFill = true
            config.widgets = LayoutConfigData.presetBento()
        case .hud:
            config.theme = .hud
            config.spacing = 0
            config.cornerRadius = 6
            config.autoFitFill = true
            config.widgets = LayoutConfigData.presetHUD()
        case .dock:
            config.theme = .bento
            config.spacing = 5
            config.cornerRadius = 6
            config.autoFitFill = true
            config.widgets = LayoutConfigData.presetDock()
        case .hardware:
            config.theme = .bento
            config.spacing = 5
            config.cornerRadius = 6
            config.autoFitFill = true
            config.widgets = LayoutConfigData.presetHardwareControl()
        }
        config.activePresetName = preset.rawValue
        selectedWidgetID = config.widgets.first?.id
    }

    func addWidget(_ kind: WidgetKind) {
        let item = WidgetItem.makeDefault(kind)
        config.widgets.append(item)
        selectedWidgetID = item.id
    }

    func duplicateWidget(id: UUID) {
        guard let idx = config.widgets.firstIndex(where: { $0.id == id }) else { return }
        var copy = config.widgets[idx]
        copy.id = UUID()
        config.widgets.insert(copy, at: idx + 1)
        selectedWidgetID = copy.id
    }

    func saveCustomPreset(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let preset = SavedPreset(
            name: trimmed,
            theme: config.theme,
            spacing: config.spacing,
            cornerRadius: config.cornerRadius,
            autoFitFill: config.autoFitFill,
            widgets: config.widgets
        )
        if let idx = config.customPresets.firstIndex(where: { $0.name == trimmed }) {
            config.customPresets[idx] = preset
        } else {
            config.customPresets.append(preset)
        }
        config.activePresetName = trimmed
    }

    func applyCustomPreset(_ preset: SavedPreset) {
        config.theme = preset.theme
        config.spacing = preset.spacing
        config.cornerRadius = preset.cornerRadius
        config.autoFitFill = preset.autoFitFill
        config.widgets = preset.widgets.map {
            var copy = $0
            copy.id = UUID()
            return copy
        }
        config.activePresetName = preset.name
        selectedWidgetID = config.widgets.first?.id
    }

    func deleteCustomPreset(id: UUID) {
        config.customPresets.removeAll { $0.id == id }
    }

    func resetToDefault() {
        let savedPresets = config.customPresets
        var fresh = LayoutConfigData()
        fresh.customPresets = savedPresets
        config = fresh
        selectedWidgetID = config.widgets.first?.id
    }

    func exportConfigJSON() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(config)
    }

    func importConfigJSON(_ data: Data) throws {
        let decoded = try JSONDecoder().decode(LayoutConfigData.self, from: data)
        guard !decoded.widgets.isEmpty else {
            throw NSError(domain: "TouchBarStudio", code: 1, userInfo: [NSLocalizedDescriptionKey: "配置文件中没有有效组件"])
        }
        config = decoded
        selectedWidgetID = decoded.widgets.first?.id
    }

    var configDirectoryURL: URL {
        configURL.deletingLastPathComponent()
    }

    func removeWidget(id: UUID) {
        guard config.widgets.count > 1 else { return }
        if let idx = config.widgets.firstIndex(where: { $0.id == id }) {
            config.widgets.remove(at: idx)
            if selectedWidgetID == id {
                selectedWidgetID = config.widgets[min(idx, config.widgets.count - 1)].id
            }
        }
    }

    func moveWidget(id: UUID, direction: Int) {
        guard let idx = config.widgets.firstIndex(where: { $0.id == id }) else { return }
        let target = idx + direction
        guard target >= 0, target < config.widgets.count else { return }
        let item = config.widgets.remove(at: idx)
        config.widgets.insert(item, at: target)
    }

    func moveWidget(from sourceID: UUID, to targetID: UUID) {
        guard sourceID != targetID,
              let fromIdx = config.widgets.firstIndex(where: { $0.id == sourceID }),
              let toIdx = config.widgets.firstIndex(where: { $0.id == targetID }) else { return }
        let item = config.widgets.remove(at: fromIdx)
        config.widgets.insert(item, at: toIdx)
    }

    func selectedWidgetIndex() -> Int? {
        guard let id = selectedWidgetID else { return nil }
        return config.widgets.firstIndex(where: { $0.id == id })
    }

    private func scheduleSaveAndSync() {
        let snapshot = config
        onConfigApplied?(snapshot)

        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [configURL] in
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: configURL, options: .atomic)
            }
        }
        saveWorkItem = item
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    // MARK: - LaunchAgent

    private var launchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.serein.touchbarstudio.plist")
    }

    var isLaunchAtLoginEnabled: Bool {
        FileManager.default.fileExists(atPath: launchAgentURL.path)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        let fm = FileManager.default
        // Remove legacy LaunchAgent if any
        let oldURL = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.serein.touchstatusbar.plist")
        try? fm.removeItem(at: oldURL)

        if enabled {
            let execPath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments[0]
            let plist: [String: Any] = [
                "Label": "com.serein.touchbarstudio",
                "ProgramArguments": [execPath, "--background"],
                "RunAtLoad": true,
                "KeepAlive": false,
            ]
            try? fm.createDirectory(at: launchAgentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                try? data.write(to: launchAgentURL, options: .atomic)
            }
        } else {
            try? fm.removeItem(at: launchAgentURL)
        }
    }
}
