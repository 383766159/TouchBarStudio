import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Studio Palette

private enum StudioPalette {
    static let canvasBG = Color(red: 0.062, green: 0.065, blue: 0.078)
    static let cardBG = Color(red: 0.095, green: 0.100, blue: 0.118)
    static let elevatedBG = Color(red: 0.125, green: 0.132, blue: 0.155)
    static let hairline = Color.white.opacity(0.08)
    static let accent = Color(red: 0.25, green: 0.54, blue: 0.98)
    static let textPrimary = Color.white.opacity(0.94)
    static let textSecondary = Color.white.opacity(0.56)
    static let textMuted = Color.white.opacity(0.38)

    static func color(hex: String) -> Color {
        var s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if s.count != 6 { s = "3B82F6" }
        var n: UInt64 = 0
        Scanner(string: s).scanHexInt64(&n)
        return Color(
            red: Double((n >> 16) & 0xFF) / 255.0,
            green: Double((n >> 8) & 0xFF) / 255.0,
            blue: Double(n & 0xFF) / 255.0
        )
    }
}

// MARK: - Main Studio Window View

struct StudioEditorView: View {
    @State private var store = StudioStore.shared
    @State private var inspectorTab: InspectorTab = .widget
    @State private var draggingID: UUID?
    @State private var launchAtLogin = StudioStore.shared.isLaunchAtLoginEnabled
    @State private var newPresetName = ""
    @State private var statusBanner: String?

    enum InspectorTab: String, CaseIterable {
        case widget = "组件属性"
        case global = "全局与预设"
    }

    var body: some View {
        VStack(spacing: 0) {
            topHeaderBar
            Divider().overlay(StudioPalette.hairline)

            hardwareStageSection
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 14)

            Divider().overlay(StudioPalette.hairline)

            HStack(spacing: 0) {
                widgetLibraryPane
                    .frame(minWidth: 390, maxWidth: .infinity)

                Divider().overlay(StudioPalette.hairline)

                inspectorPane
                    .frame(width: 326)
            }
            .frame(maxHeight: .infinity)
        }
        .background(StudioPalette.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(.dark)
        .frame(minWidth: 880, minHeight: 620)
        .overlay(alignment: .bottom) {
            if let msg = statusBanner {
                Text(msg)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(StudioPalette.elevatedBG))
                    .overlay(Capsule().stroke(StudioPalette.accent.opacity(0.6), lineWidth: 1))
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func flashStatus(_ text: String) {
        withAnimation(.snappy(duration: 0.2)) { statusBanner = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if statusBanner == text {
                withAnimation(.easeOut(duration: 0.25)) { statusBanner = nil }
            }
        }
    }

    // MARK: - Top Unified Titlebar Header (Clears macOS Traffic Lights)

    private var topHeaderBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 24, height: 24)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(StudioPalette.accent.opacity(0.18))
                            .frame(width: 24, height: 24)
                        Image(systemName: "menubar.rectangle")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(StudioPalette.accent)
                    }
                }

                Text("TouchBar Studio")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(StudioPalette.textPrimary)

                HStack(spacing: 4) {
                    Circle()
                        .fill(store.config.isEnabled ? Color.green : Color.gray)
                        .frame(width: 6, height: 6)
                    Text(store.config.isEnabled ? "实时同步" : "已暂停")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(StudioPalette.textSecondary)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(StudioPalette.cardBG))
                .overlay(Capsule().stroke(StudioPalette.hairline, lineWidth: 1))
            }

            Spacer()

            // Built-in presets switcher
            HStack(spacing: 4) {
                ForEach(BuiltinPreset.allCases) { preset in
                    let active = store.config.activePresetName == preset.rawValue
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            store.applyPreset(preset)
                        }
                    } label: {
                        Text(shortPresetTitle(preset))
                            .font(.system(size: 11, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? Color.white : StudioPalette.textSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(active ? StudioPalette.accent.opacity(0.85) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(StudioPalette.cardBG))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(StudioPalette.hairline, lineWidth: 1))

            Spacer()

            Toggle(isOn: Binding(
                get: { store.config.isEnabled },
                set: { store.config.isEnabled = $0 }
            )) {
                Text("接管")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(StudioPalette.textSecondary)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
        }
        // Leave 78pt leading inset for macOS close/minimize/zoom traffic light buttons in unified titlebar
        .padding(.leading, 78)
        .padding(.trailing, 18)
        .padding(.top, 11)
        .padding(.bottom, 10)
    }

    private func shortPresetTitle(_ p: BuiltinPreset) -> String {
        switch p {
        case .bento: return "Bento 全能"
        case .hud: return "无缝 HUD"
        case .dock: return "效率 Dock"
        case .hardware: return "硬件调节"
        }
    }

    // MARK: - 1:1 Interactive Hardware Preview Stage

    private var hardwareStageSection: some View {
        let targetW = store.targetCanvasWidth
        let reqW = store.requestedTotalWidth
        let resolved = store.resolvedWidths(for: targetW)
        let ratio = min(reqW / max(targetW, 1), 1.3)
        let pct = Int((reqW / max(targetW, 1) * 100).rounded())
        let isOverflow = reqW > targetW + 6

        return VStack(spacing: 10) {
            HStack {
                Text("实时 Touch Bar 画布")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(StudioPalette.textSecondary)
                Text("点击选中 · 左右拖拽排序")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioPalette.textMuted)
                Spacer()
                if let selID = store.selectedWidgetID,
                   let selIdx = store.selectedWidgetIndex() {
                    HStack(spacing: 4) {
                        miniActionBtn("chevron.left", help: "向左移动", disabled: selIdx == 0) {
                            withAnimation(.snappy(duration: 0.18)) { store.moveWidget(id: selID, direction: -1) }
                        }
                        miniActionBtn("chevron.right", help: "向右移动", disabled: selIdx >= store.config.widgets.count - 1) {
                            withAnimation(.snappy(duration: 0.18)) { store.moveWidget(id: selID, direction: 1) }
                        }
                        miniActionBtn("plus.square.on.square", help: "复制组件", disabled: false) {
                            withAnimation(.snappy(duration: 0.18)) { store.duplicateWidget(id: selID) }
                        }
                        miniActionBtn("trash", help: "删除组件 (⌘⌫)", tint: .red.opacity(0.85), disabled: store.config.widgets.count <= 1) {
                            withAnimation(.snappy(duration: 0.18)) { store.removeWidget(id: selID) }
                        }
                        .keyboardShortcut(.delete, modifiers: .command)
                    }
                }
            }

            // Realistic MacBook Pro Touch Bar Bezel
            GeometryReader { geo in
                let innerAvail = max(geo.size.width - 114, 420)
                let scale = innerAvail / targetW

                HStack(spacing: 8) {
                    // Physical esc key
                    Text("esc")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.75))
                        .frame(width: 44, height: 34)
                        .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color(white: 0.09)))
                        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 0.8))

                    // OLED Touch Bar Strip
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.black)

                        HStack(spacing: store.effectiveSpacing * scale) {
                            ForEach(Array(store.config.widgets.enumerated()), id: \.element.id) { idx, item in
                                let w = max(14, (resolved[item.id] ?? CGFloat(item.width)) * scale)
                                let isSelected = store.selectedWidgetID == item.id

                                HStack(spacing: 0) {
                                    if store.config.theme == .hud && idx > 0 {
                                        Rectangle()
                                            .fill(Color.white.opacity(0.14))
                                            .frame(width: 1, height: 16)
                                    }
                                    HardwareWidgetPreviewChip(
                                        item: item,
                                        theme: store.config.theme,
                                        cornerRadius: CGFloat(store.config.cornerRadius) * min(scale, 1.0),
                                        isSelected: isSelected
                                    )
                                    .frame(width: w, height: 30)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        store.selectedWidgetID = item.id
                                        inspectorTab = .widget
                                    }
                                    .onDrag {
                                        draggingID = item.id
                                        return NSItemProvider(object: item.id.uuidString as NSString)
                                    }
                                    .onDrop(of: [.plainText], delegate: WidgetDropDelegate(
                                        targetID: item.id,
                                        draggingID: $draggingID,
                                        store: store
                                    ))
                                }
                            }
                        }
                        .padding(.horizontal, 2)
                        .background(
                            store.config.theme == .hud
                                ? RoundedRectangle(cornerRadius: CGFloat(store.config.cornerRadius), style: .continuous)
                                    .fill(Color(red: 0.09, green: 0.095, blue: 0.11))
                                : nil
                        )
                    }
                    .frame(width: innerAvail + 4, height: 34)
                    .clipped()

                    // Physical Touch ID sensor
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(white: 0.08))
                        .frame(width: 34, height: 34)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.white.opacity(0.11), lineWidth: 0.8)
                        )
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.22), Color(white: 0.15)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
            }
            .frame(height: 52)

            // Capacity bar & quick layout switches
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule()
                                .fill(isOverflow ? Color.orange : (pct >= 88 ? StudioPalette.accent : Color.green))
                                .frame(width: max(6, g.size.width * min(ratio, 1.0)))
                        }
                    }
                    .frame(width: 110, height: 5)

                    Text(
                        isOverflow
                            ? "已请求 \(Int(reqW)) / \(Int(targetW)) pt（已自动微缩）"
                            : "密度 \(Int(reqW)) / \(Int(targetW)) pt · \(store.config.autoFitFill ? "自动铺满 100%" : "\(pct)%")"
                    )
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(isOverflow ? Color.orange : StudioPalette.textSecondary)
                }

                Spacer()

                Toggle("自动铺满", isOn: Binding(
                    get: { store.config.autoFitFill },
                    set: { store.config.autoFitFill = $0 }
                ))
                .toggleStyle(.checkbox)
                .font(.system(size: 11))
                .foregroundStyle(StudioPalette.textSecondary)

                Picker("", selection: Binding(
                    get: { store.config.fullWidth },
                    set: { store.config.fullWidth = $0 }
                )) {
                    Text("全宽接管").tag(true)
                    Text("保留控制条").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 148)
                .controlSize(.small)
            }
        }
    }

    private func miniActionBtn(_ symbol: String, help: String, tint: Color = StudioPalette.textPrimary, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(disabled ? StudioPalette.textMuted : tint)
                .frame(width: 24, height: 22)
                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(StudioPalette.cardBG))
                .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(StudioPalette.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(help)
        .disabled(disabled)
    }

    // MARK: - Left Pane: Widget Library

    private var widgetLibraryPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(WidgetCategory.allCases) { category in
                    let kinds = WidgetKind.allCases.filter { $0.category == category }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(category.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(StudioPalette.textMuted)
                            .textCase(.uppercase)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                            ForEach(kinds) { kind in
                                WidgetLibraryCard(
                                    kind: kind,
                                    activeCount: store.config.widgets.filter { $0.kind == kind }.count
                                ) {
                                    withAnimation(.snappy(duration: 0.18)) {
                                        store.addWidget(kind)
                                        inspectorTab = .widget
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
    }

    // MARK: - Right Pane: Inspector

    private var inspectorPane: some View {
        VStack(spacing: 0) {
            Picker("", selection: $inspectorTab) {
                ForEach(InspectorTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider().overlay(StudioPalette.hairline)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if inspectorTab == .widget {
                        widgetInspectorContent
                    } else {
                        globalInspectorContent
                    }
                }
                .padding(16)
            }
        }
        .background(StudioPalette.cardBG.opacity(0.55))
    }

    @ViewBuilder
    private var widgetInspectorContent: some View {
        if let idx = store.selectedWidgetIndex() {
            let item = store.config.widgets[idx]

            HStack(spacing: 8) {
                Image(systemName: item.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(StudioPalette.color(hex: item.kind.accentHex))
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(StudioPalette.color(hex: item.kind.accentHex).opacity(0.15)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.kind.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(StudioPalette.textPrimary)
                    Text("位置 #\(idx + 1) · 基础宽度 \(Int(item.width)) pt")
                        .font(.system(size: 10.5))
                        .foregroundStyle(StudioPalette.textMuted)
                }
                Spacer()
            }

            inspectorSection("尺寸与铺满") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("基础宽度")
                            .font(.system(size: 11.5))
                            .foregroundStyle(StudioPalette.textSecondary)
                        Spacer()
                        Text("\(Int(item.width)) pt")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(StudioPalette.textPrimary)
                    }
                    Slider(
                        value: Binding(
                            get: { store.config.widgets[idx].width },
                            set: { store.config.widgets[idx].width = $0 }
                        ),
                        in: item.kind.minWidth...item.kind.maxWidth,
                        step: 2
                    )
                    .controlSize(.small)

                    Toggle("弹性伸展（自动吃满剩余空隙）", isOn: Binding(
                        get: { store.config.widgets[idx].isFlexible },
                        set: { store.config.widgets[idx].isFlexible = $0 }
                    ))
                    .font(.system(size: 11.5))
                    .foregroundStyle(StudioPalette.textSecondary)
                }
            }

            // Per-widget options
            switch item.kind {
            case .telemetry:
                inspectorSection("显示指标") {
                    VStack(alignment: .leading, spacing: 7) {
                        widgetToggle("显示 CPU 占用", binding: Binding(get: { store.config.widgets[idx].showCPU }, set: { store.config.widgets[idx].showCPU = $0 }))
                        widgetToggle("CPU 实时折线图", binding: Binding(get: { store.config.widgets[idx].showCPUSparkline }, set: { store.config.widgets[idx].showCPUSparkline = $0 }))
                        widgetToggle("显示内存占用", binding: Binding(get: { store.config.widgets[idx].showMemory }, set: { store.config.widgets[idx].showMemory = $0 }))
                        widgetToggle("内存进度条", binding: Binding(get: { store.config.widgets[idx].showMemoryBar }, set: { store.config.widgets[idx].showMemoryBar = $0 }))
                        widgetToggle("显示双行实时网速", binding: Binding(get: { store.config.widgets[idx].showNetwork }, set: { store.config.widgets[idx].showNetwork = $0 }))
                    }
                }

            case .quickActions:
                inspectorSection("包含的快捷按钮") {
                    VStack(alignment: .leading, spacing: 10) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                            ForEach(QuickActionType.allCases) { act in
                                let on = store.config.widgets[idx].quickActions.contains(act)
                                Button {
                                    var list = store.config.widgets[idx].quickActions
                                    if let pos = list.firstIndex(of: act) {
                                        if list.count > 1 { list.remove(at: pos) }
                                    } else {
                                        list.append(act)
                                    }
                                    store.config.widgets[idx].quickActions = list
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: act.symbol)
                                            .font(.system(size: 11))
                                        Text(act.title)
                                            .font(.system(size: 11, weight: .medium))
                                        Spacer()
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(on ? Color.white : StudioPalette.textSecondary)
                                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(on ? StudioPalette.accent.opacity(0.28) : StudioPalette.elevatedBG))
                                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(on ? StudioPalette.accent.opacity(0.7) : StudioPalette.hairline, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Divider().overlay(StudioPalette.hairline)

                        widgetToggle(
                            "防误触二次确认（勿扰 / 锁屏 / 息屏）",
                            binding: Binding(
                                get: { store.config.widgets[idx].safeTapGuard },
                                set: { store.config.widgets[idx].safeTapGuard = $0 }
                            )
                        )
                    }
                }

            case .battery:
                inspectorSection("电池显示") {
                    widgetToggle("显示实时充电/放电功率 (W)", binding: Binding(get: { store.config.widgets[idx].showBatteryWatts }, set: { store.config.widgets[idx].showBatteryWatts = $0 }))
                }

            case .clock:
                inspectorSection("时间格式") {
                    VStack(alignment: .leading, spacing: 7) {
                        widgetToggle("显示日期 (MM/dd)", binding: Binding(get: { store.config.widgets[idx].showDate }, set: { store.config.widgets[idx].showDate = $0 }))
                        widgetToggle("显示星期 (周三)", binding: Binding(get: { store.config.widgets[idx].showWeekday }, set: { store.config.widgets[idx].showWeekday = $0 }))
                        widgetToggle("显示秒数 (:ss)", binding: Binding(get: { store.config.widgets[idx].showSeconds }, set: { store.config.widgets[idx].showSeconds = $0 }))
                    }
                }

            case .appDock:
                inspectorSection("已固定应用") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(store.config.widgets[idx].appPaths.enumerated()), id: \.offset) { aIdx, path in
                            HStack(spacing: 6) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                                    .resizable()
                                    .frame(width: 16, height: 16)
                                Text(URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(StudioPalette.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Button {
                                    if store.config.widgets[idx].appPaths.count > 1 {
                                        store.config.widgets[idx].appPaths.remove(at: aIdx)
                                    }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(StudioPalette.textMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        }

                        Button {
                            let panel = NSOpenPanel()
                            panel.allowedContentTypes = [.application]
                            panel.directoryURL = URL(fileURLWithPath: "/Applications")
                            panel.allowsMultipleSelection = false
                            if panel.runModal() == .OK, let url = panel.url {
                                if !store.config.widgets[idx].appPaths.contains(url.path) {
                                    store.config.widgets[idx].appPaths.append(url.path)
                                }
                            }
                        } label: {
                            Label("添加应用…", systemImage: "plus")
                                .font(.system(size: 11.5, weight: .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(StudioPalette.elevatedBG))
                        }
                        .buttonStyle(.plain)
                    }
                }

            case .shellScript:
                inspectorSection("自定义 Shell 命令") {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("默认标签", text: Binding(
                            get: { store.config.widgets[idx].shellLabel },
                            set: { store.config.widgets[idx].shellLabel = $0 }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11.5))

                        TextField("zsh 命令（取首行输出）", text: Binding(
                            get: { store.config.widgets[idx].shellCommand },
                            set: { store.config.widgets[idx].shellCommand = $0 }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11, design: .monospaced))

                        HStack {
                            Text("刷新间隔")
                                .font(.system(size: 11))
                                .foregroundStyle(StudioPalette.textSecondary)
                            Spacer()
                            Text("\(Int(store.config.widgets[idx].shellInterval)) 秒")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                        }
                        Slider(
                            value: Binding(
                                get: { store.config.widgets[idx].shellInterval },
                                set: { store.config.widgets[idx].shellInterval = $0 }
                            ),
                            in: 2...120,
                            step: 1
                        )
                        .controlSize(.small)
                    }
                }

            case .volumeSlider:
                inspectorTip("在实体 Touch Bar 上直接左右滑动即可无级调音量；点击左侧喇叭图标可一键静音。")
            case .brightnessSlider:
                inspectorTip("调用原生 DisplayServices 接口，在 Touch Bar 上手指左右滑动即可实时调节屏幕亮度。")
            case .nowPlaying:
                inspectorTip("支持 Apple Music、Spotify 及常见播放器，点击歌名可切回播放器，右侧按键全局控制切歌与播放。")
            case .spacer:
                inspectorTip("仅在你想手动拉开某两个区域的距离时使用；建议默认开启「自动铺满」让主组件吃满宽度。")
            }
        } else {
            Text("点击上方画布中的任意组件即可编辑它的属性。")
                .font(.system(size: 12))
                .foregroundStyle(StudioPalette.textSecondary)
                .padding(.top, 20)
        }
    }

    private var globalInspectorContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            inspectorSection("视觉风格") {
                VStack(spacing: 6) {
                    ForEach(BarTheme.allCases) { theme in
                        let selected = store.config.theme == theme
                        Button {
                            withAnimation(.snappy(duration: 0.18)) {
                                store.config.theme = theme
                            }
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(theme.displayName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(StudioPalette.textPrimary)
                                    Text(theme.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(StudioPalette.textMuted)
                                }
                                Spacer()
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected ? StudioPalette.accent : StudioPalette.textMuted)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(selected ? StudioPalette.accent.opacity(0.14) : StudioPalette.elevatedBG))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(selected ? StudioPalette.accent.opacity(0.65) : StudioPalette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            inspectorSection("间距与圆角") {
                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Text("组件间距")
                            .font(.system(size: 11.5))
                            .foregroundStyle(StudioPalette.textSecondary)
                        Spacer()
                        Text(store.config.theme == .hud ? "0 pt（HUD 无缝）" : "\(Int(store.config.spacing)) pt")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    }
                    Slider(
                        value: Binding(
                            get: { store.config.spacing },
                            set: { store.config.spacing = $0 }
                        ),
                        in: 0...10,
                        step: 1
                    )
                    .disabled(store.config.theme == .hud)
                    .controlSize(.small)

                    HStack {
                        Text("胶囊圆角")
                            .font(.system(size: 11.5))
                            .foregroundStyle(StudioPalette.textSecondary)
                        Spacer()
                        Text("\(Int(store.config.cornerRadius)) pt")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    }
                    Slider(
                        value: Binding(
                            get: { store.config.cornerRadius },
                            set: { store.config.cornerRadius = $0 }
                        ),
                        in: 0...10,
                        step: 1
                    )
                    .controlSize(.small)
                }
            }

            inspectorSection("我的自定义预设") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        TextField("输入预设名称…", text: $newPresetName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11.5))
                        Button("保存") {
                            let name = newPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty else { return }
                            store.saveCustomPreset(name: name)
                            newPresetName = ""
                            flashStatus("已保存预设「\(name)」")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(newPresetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if !store.config.customPresets.isEmpty {
                        ForEach(store.config.customPresets) { preset in
                            HStack(spacing: 6) {
                                Button {
                                    withAnimation(.snappy(duration: 0.18)) {
                                        store.applyCustomPreset(preset)
                                    }
                                    flashStatus("已应用预设「\(preset.name)」")
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: store.config.activePresetName == preset.name ? "checkmark.circle.fill" : "sparkles")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(StudioPalette.accent)
                                        Text(preset.name)
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(StudioPalette.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.deleteCustomPreset(id: preset.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(StudioPalette.textMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(StudioPalette.elevatedBG))
                        }
                    }
                }
            }

            inspectorSection("系统集成与配置备份") {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("截图行为", selection: Binding(
                        get: { store.config.screenshotMode },
                        set: { store.config.screenshotMode = $0 }
                    )) {
                        ForEach(ScreenshotMode.allCases) { m in
                            Text(m.title).tag(m)
                        }
                    }
                    .font(.system(size: 11.5))

                    Toggle("开机自动启动", isOn: $launchAtLogin)
                        .font(.system(size: 11.5))
                        .foregroundStyle(StudioPalette.textSecondary)
                        .onChange(of: launchAtLogin) { _, newVal in
                            store.setLaunchAtLogin(newVal)
                        }

                    Divider().overlay(StudioPalette.hairline)

                    HStack(spacing: 6) {
                        actionPillButton("导出配置", symbol: "square.and.arrow.up") { exportConfig() }
                        actionPillButton("导入配置", symbol: "square.and.arrow.down") { importConfig() }
                    }
                    HStack(spacing: 6) {
                        actionPillButton("打开配置目录", symbol: "folder") {
                            NSWorkspace.shared.open(store.configDirectoryURL)
                        }
                        actionPillButton("恢复默认", symbol: "arrow.counterclockwise") {
                            withAnimation(.snappy(duration: 0.2)) { store.resetToDefault() }
                            flashStatus("已恢复默认 Bento 布局")
                        }
                    }
                }
            }

            inspectorTip("低内存模式：关闭此编辑窗口后，所有界面资源会立即释放，后台仅保留纯 AppKit 驱动 Touch Bar。")
        }
    }

    private func actionPillButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(StudioPalette.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(StudioPalette.elevatedBG))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(StudioPalette.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func exportConfig() {
        guard let data = store.exportConfigJSON() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "TouchBarStudio-Layout.json"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                flashStatus("已导出配置到 \(url.lastPathComponent)")
            } catch {
                flashStatus("导出失败：\(error.localizedDescription)")
            }
        }
    }

    private func importConfig() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                try store.importConfigJSON(data)
                flashStatus("已导入配置 \(url.lastPathComponent)")
            } catch {
                flashStatus("导入失败：格式无效")
            }
        }
    }

    private func inspectorSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(StudioPalette.textMuted)
            content()
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(StudioPalette.cardBG))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(StudioPalette.hairline, lineWidth: 1))
        }
    }

    private func widgetToggle(_ title: String, binding: Binding<Bool>) -> some View {
        Toggle(title, isOn: binding)
            .font(.system(size: 11.5))
            .foregroundStyle(StudioPalette.textSecondary)
            .toggleStyle(.switch)
            .controlSize(.mini)
    }

    private func inspectorTip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(StudioPalette.textMuted)
            .lineSpacing(3)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.03)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(StudioPalette.hairline, lineWidth: 1))
    }
}

// MARK: - Subviews

private struct WidgetLibraryCard: View {
    let kind: WidgetKind
    let activeCount: Int
    let onAdd: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onAdd) {
            HStack(spacing: 10) {
                Image(systemName: kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(StudioPalette.color(hex: kind.accentHex))
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(StudioPalette.color(hex: kind.accentHex).opacity(0.14))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(kind.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(StudioPalette.textPrimary)
                        if activeCount > 0 {
                            Text("×\(activeCount)")
                                .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(StudioPalette.accent)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(StudioPalette.accent.opacity(0.16)))
                        }
                    }
                    Text("\(Int(kind.defaultWidth)) pt\(kind.defaultFlexible ? " · 弹性" : "")")
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(StudioPalette.textMuted)
                }

                Spacer(minLength: 2)

                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isHovered ? StudioPalette.textPrimary : StudioPalette.textMuted)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovered ? StudioPalette.elevatedBG : StudioPalette.cardBG)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isHovered ? Color.white.opacity(0.15) : StudioPalette.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - WYSIWYG Miniature Touch Bar Widget Preview Chips

private struct HardwareWidgetPreviewChip: View {
    let item: WidgetItem
    let theme: BarTheme
    let cornerRadius: CGFloat
    let isSelected: Bool

    var body: some View {
        ZStack {
            if theme == .bento {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(red: 0.125, green: 0.130, blue: 0.150))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.09), lineWidth: 0.7)
                    )
            } else if theme == .minimal {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.black)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.06), lineWidth: 0.6)
                    )
            }

            chipContent
                .padding(.horizontal, 5)
        }
        .overlay(
            RoundedRectangle(cornerRadius: max(cornerRadius, 4), style: .continuous)
                .stroke(isSelected ? StudioPalette.accent : Color.clear, lineWidth: 1.8)
        )
    }

    @ViewBuilder
    private var chipContent: some View {
        switch item.kind {
        case .quickActions:
            HStack(spacing: 6) {
                ForEach(item.quickActions.prefix(5)) { act in
                    Image(systemName: act.symbol)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                }
            }

        case .nowPlaying:
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.33, blue: 0.49).opacity(0.26))
                    .frame(width: 14, height: 14)
                    .overlay(
                        Image(systemName: "music.note")
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(Color(red: 1.0, green: 0.33, blue: 0.49))
                    )
                Text("Now Playing")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.86))
                    .lineLimit(1)
                Spacer(minLength: 2)
                HStack(spacing: 4) {
                    Image(systemName: "backward.fill").font(.system(size: 7.5))
                    Image(systemName: "play.fill").font(.system(size: 8.5))
                    Image(systemName: "forward.fill").font(.system(size: 7.5))
                }
                .foregroundStyle(Color.white.opacity(0.88))
            }

        case .telemetry:
            HStack(spacing: 6) {
                if item.showCPU {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CPU 24%")
                            .font(.system(size: 7.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.9))
                        if item.showCPUSparkline {
                            MiniPreviewSparkline()
                                .frame(height: 6)
                        }
                    }
                }
                if item.showMemory {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MEM 62%")
                            .font(.system(size: 7.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.9))
                        if item.showMemoryBar {
                            Capsule()
                                .fill(Color.white.opacity(0.14))
                                .frame(height: 3)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(red: 0.32, green: 0.83, blue: 0.98))
                                        .frame(width: 24, height: 3)
                                }
                        }
                    }
                }
                if item.showNetwork {
                    VStack(alignment: .trailing, spacing: 0.5) {
                        Text("↓2.4M")
                            .font(.system(size: 7, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color(red: 0.32, green: 0.83, blue: 0.98))
                        Text("↑180K")
                            .font(.system(size: 7, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color(red: 0.72, green: 0.58, blue: 1.0))
                    }
                }
            }

        case .battery:
            HStack(spacing: 3) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(Color(red: 0.28, green: 0.87, blue: 0.56))
                Text(item.showBatteryWatts ? "87% · 28W" : "87%")
                    .font(.system(size: 8.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.92))
                    .lineLimit(1)
            }

        case .volumeSlider, .brightnessSlider:
            let tint = item.kind == .volumeSlider
                ? Color(red: 0.32, green: 0.83, blue: 0.98)
                : Color(red: 0.99, green: 0.76, blue: 0.24)
            HStack(spacing: 4) {
                Image(systemName: item.kind.symbol)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(tint)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.15)).frame(height: 3.5)
                        Capsule().fill(tint).frame(width: max(6, g.size.width * 0.62), height: 3.5)
                        Circle()
                            .fill(Color.white)
                            .frame(width: 7, height: 7)
                            .offset(x: max(3, g.size.width * 0.62 - 3.5))
                    }
                    .frame(maxHeight: .infinity)
                }
            }

        case .appDock:
            HStack(spacing: 4) {
                ForEach(item.appPaths.prefix(5), id: \.self) { path in
                    Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                        .resizable()
                        .frame(width: 14, height: 14)
                }
            }

        case .clock:
            Text(formattedClockPreview)
                .font(.system(size: 9, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.92))
                .lineLimit(1)

        case .shellScript:
            HStack(spacing: 4) {
                Image(systemName: "terminal.fill")
                    .font(.system(size: 8.5))
                    .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.98))
                Text(item.shellLabel)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.88))
                    .lineLimit(1)
            }

        case .spacer:
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .stroke(style: StrokeStyle(lineWidth: 0.8, dash: [3, 2]))
                .foregroundStyle(Color.white.opacity(0.22))
                .padding(.vertical, 5)
        }
    }

    private var formattedClockPreview: String {
        var parts: [String] = []
        if item.showDate { parts.append("12/30") }
        if item.showWeekday { parts.append("周三") }
        parts.append(item.showSeconds ? "19:45:00" : "19:45")
        return parts.joined(separator: " ")
    }
}

private struct MiniPreviewSparkline: View {
    private let points: [CGFloat] = [0.25, 0.45, 0.35, 0.70, 0.55, 0.85, 0.60, 0.72]

    var body: some View {
        GeometryReader { geo in
            Path { p in
                let step = geo.size.width / CGFloat(max(points.count - 1, 1))
                for (i, val) in points.enumerated() {
                    let pt = CGPoint(x: CGFloat(i) * step, y: geo.size.height * (1 - val))
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }
            .stroke(Color(red: 0.28, green: 0.87, blue: 0.56), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }
    }
}

private struct WidgetDropDelegate: DropDelegate {
    let targetID: UUID
    @Binding var draggingID: UUID?
    let store: StudioStore

    func dropEntered(info: DropInfo) {
        guard let source = draggingID, source != targetID else { return }
        withAnimation(.snappy(duration: 0.16)) {
            store.moveWidget(from: source, to: targetID)
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingID = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
