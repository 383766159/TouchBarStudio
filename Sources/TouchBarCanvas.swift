import AppKit

// MARK: - Palette & Shared Helpers

enum OLEDStyle {
    static let barHeight: CGFloat = 30
    static let pillHeight: CGFloat = 28

    static let bentoBG = NSColor(calibratedRed: 0.115, green: 0.120, blue: 0.138, alpha: 1.0)
    static let bentoPressed = NSColor(calibratedRed: 0.19, green: 0.20, blue: 0.23, alpha: 1.0)
    static let hudBG = NSColor(calibratedRed: 0.088, green: 0.092, blue: 0.106, alpha: 1.0)
    static let minimalBG = NSColor(calibratedWhite: 0.0, alpha: 1.0)

    static let hairline = NSColor(calibratedWhite: 1.0, alpha: 0.085)
    static let divider = NSColor(calibratedWhite: 1.0, alpha: 0.12)

    static let textPrimary = NSColor(calibratedWhite: 0.96, alpha: 1.0)
    static let textSecondary = NSColor(calibratedWhite: 0.58, alpha: 1.0)
    static let textMuted = NSColor(calibratedWhite: 0.42, alpha: 1.0)

    static let green = NSColor(calibratedRed: 0.28, green: 0.87, blue: 0.56, alpha: 1.0)
    static let amber = NSColor(calibratedRed: 0.99, green: 0.76, blue: 0.24, alpha: 1.0)
    static let red = NSColor(calibratedRed: 1.00, green: 0.37, blue: 0.35, alpha: 1.0)
    static let cyan = NSColor(calibratedRed: 0.32, green: 0.83, blue: 0.98, alpha: 1.0)
    static let violet = NSColor(calibratedRed: 0.72, green: 0.58, blue: 1.00, alpha: 1.0)
    static let pink = NSColor(calibratedRed: 1.00, green: 0.33, blue: 0.49, alpha: 1.0)
    static let blue = NSColor(calibratedRed: 0.33, green: 0.62, blue: 1.00, alpha: 1.0)

    static let muteActiveBG = NSColor(calibratedRed: 0.46, green: 0.15, blue: 0.15, alpha: 1.0)
    static let dndActiveBG = NSColor(calibratedRed: 0.27, green: 0.20, blue: 0.52, alpha: 1.0)

    static func symbol(_ name: String, size: CGFloat = 12.5, weight: NSFont.Weight = .medium) -> NSImage? {
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg)
    }

    static func applyContainerStyle(_ view: NSView, theme: BarTheme, cornerRadius: CGFloat) {
        view.wantsLayer = true
        guard let layer = view.layer else { return }
        switch theme {
        case .bento:
            layer.backgroundColor = bentoBG.cgColor
            layer.cornerRadius = cornerRadius
            layer.borderWidth = 0.5
            layer.borderColor = hairline.cgColor
        case .hud:
            layer.backgroundColor = NSColor.clear.cgColor
            layer.cornerRadius = 0
            layer.borderWidth = 0
        case .minimal:
            layer.backgroundColor = minimalBG.cgColor
            layer.cornerRadius = cornerRadius
            layer.borderWidth = 0.5
            layer.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.05).cgColor
        }
    }
}

// MARK: - Protocol for Live Widget Updates

@MainActor
protocol LiveTouchWidget: AnyObject {
    func updateTelemetry(_ snapshot: TelemetrySnapshot)
    func updateMedia(_ state: NowPlayingState)
    func updateClockAndControls()
}

extension LiveTouchWidget {
    func updateTelemetry(_ snapshot: TelemetrySnapshot) {}
    func updateMedia(_ state: NowPlayingState) {}
    func updateClockAndControls() {}
}

// MARK: - CoreGraphics Micro-Charts (Ultra-low memory vector drawing)

final class MiniSparklineView: NSView {
    private var samples: [Double] = Array(repeating: 0, count: 24)
    private var strokeColor: NSColor = OLEDStyle.green

    override var isOpaque: Bool { false }

    func update(samples: [Double], color: NSColor) {
        self.samples = samples
        self.strokeColor = color
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard samples.count > 1, bounds.width > 4, bounds.height > 2 else { return }
        let w = bounds.width
        let h = bounds.height
        let stepX = w / CGFloat(samples.count - 1)

        let path = NSBezierPath()
        let fill = NSBezierPath()

        for (i, val) in samples.enumerated() {
            let x = CGFloat(i) * stepX
            let norm = CGFloat(min(max(val / 100.0, 0.04), 1.0))
            let y = norm * (h - 1.5) + 0.75
            if i == 0 {
                path.move(to: NSPoint(x: x, y: y))
                fill.move(to: NSPoint(x: x, y: 0))
                fill.line(to: NSPoint(x: x, y: y))
            } else {
                path.line(to: NSPoint(x: x, y: y))
                fill.line(to: NSPoint(x: x, y: y))
            }
        }
        fill.line(to: NSPoint(x: w, y: 0))
        fill.close()

        strokeColor.withAlphaComponent(0.22).setFill()
        fill.fill()

        strokeColor.setStroke()
        path.lineWidth = 1.25
        path.lineJoinStyle = .round
        path.lineCapStyle = .round
        path.stroke()
    }
}

final class MiniBarMeterView: NSView {
    private var fraction: CGFloat = 0
    private var fillColor: NSColor = OLEDStyle.cyan

    override var isOpaque: Bool { false }

    func update(fraction: Double, color: NSColor) {
        self.fraction = CGFloat(min(max(fraction, 0.02), 1.0))
        self.fillColor = color
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let track = NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        NSColor(calibratedWhite: 1.0, alpha: 0.12).setFill()
        track.fill()

        let fillW = max(bounds.height, bounds.width * fraction)
        let fillRect = NSRect(x: 0, y: 0, width: fillW, height: bounds.height)
        let bar = NSBezierPath(roundedRect: fillRect, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        fillColor.setFill()
        bar.fill()
    }
}

// MARK: - 1. Quick Actions Widget (Uniform Keycaps + Anti-Mistap Guard)

extension Notification.Name {
    static let touchBarControlsDidMutate = Notification.Name("com.serein.touchbarstudio.controlsDidMutate")
}

final class QuickActionsWidgetView: NSView, LiveTouchWidget {
    private let actions: [QuickActionType]
    private let screenshotMode: ScreenshotMode
    private let theme: BarTheme
    private let cornerRadius: CGFloat
    private let safeTapGuard: Bool

    private var buttons: [(QuickActionType, NSButton)] = []
    private var armedAction: QuickActionType?
    private var armedResetWorkItem: DispatchWorkItem?
    private var lastTapTimestamp: CFAbsoluteTime = 0
    private var lastTappedAction: QuickActionType?

    private static let guardedActions: Set<QuickActionType> = [.dnd, .lock, .sleepDisplay]

    init(item: WidgetItem, theme: BarTheme, screenshotMode: ScreenshotMode, cornerRadius: CGFloat) {
        self.actions = item.quickActions.isEmpty ? [.screenshot, .mute, .dnd, .lock] : item.quickActions
        self.screenshotMode = screenshotMode
        self.theme = theme
        self.cornerRadius = cornerRadius
        self.safeTapGuard = item.safeTapGuard
        super.init(frame: .zero)
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        for (idx, act) in actions.enumerated() {
            let btn = NSButton(title: "", target: self, action: #selector(onTap(_:)))
            btn.tag = idx
            btn.isBordered = false
            btn.wantsLayer = true
            btn.layer?.cornerRadius = max(3.5, cornerRadius - 1.5)
            btn.imagePosition = .imageOnly
            btn.imageScaling = .scaleNone
            btn.image = OLEDStyle.symbol(act.symbol, size: 12.5, weight: .medium)
            btn.contentTintColor = OLEDStyle.textPrimary
            addSubview(btn)
            buttons.append((act, btn))
        }
        updateClockAndControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let count = buttons.count
        guard count > 0, bounds.width > 8, bounds.height > 4 else { return }

        let insetX: CGFloat = 3
        let insetY: CGFloat = 2
        let gap: CGFloat = theme == .bento ? 4 : 2
        let totalGap = gap * CGFloat(max(0, count - 1))
        let slotW = (bounds.width - insetX * 2 - totalGap) / CGFloat(count)
        let slotH = bounds.height - insetY * 2

        for (idx, (_, btn)) in buttons.enumerated() {
            let x = insetX + CGFloat(idx) * (slotW + gap)
            btn.frame = NSRect(x: floor(x), y: insetY, width: floor(slotW), height: slotH)
        }
    }

    func updateClockAndControls() {
        let muted = AudioController.shared.isMuted()
        let dnd = QuickActionHelper.isDoNotDisturbActive()
        let idleBG = theme == .bento
            ? NSColor(calibratedWhite: 1.0, alpha: 0.045).cgColor
            : NSColor.clear.cgColor

        for (act, btn) in buttons {
            let isArmed = (armedAction == act)
            if isArmed {
                btn.image = OLEDStyle.symbol("checkmark", size: 12, weight: .bold)
                btn.layer?.backgroundColor = OLEDStyle.amber.withAlphaComponent(0.28).cgColor
                btn.layer?.borderWidth = 1.0
                btn.layer?.borderColor = OLEDStyle.amber.withAlphaComponent(0.85).cgColor
                btn.contentTintColor = OLEDStyle.amber
                continue
            }

            btn.layer?.borderWidth = 0
            btn.layer?.borderColor = nil

            switch act {
            case .mute:
                btn.image = OLEDStyle.symbol(muted ? "speaker.slash.fill" : "speaker.wave.2.fill", size: 12.5, weight: .medium)
                btn.layer?.backgroundColor = muted ? OLEDStyle.muteActiveBG.cgColor : idleBG
                btn.contentTintColor = muted ? NSColor(calibratedRed: 1, green: 0.68, blue: 0.65, alpha: 1) : OLEDStyle.textPrimary
            case .dnd:
                btn.image = OLEDStyle.symbol(act.symbol, size: 12.5, weight: .medium)
                btn.layer?.backgroundColor = dnd ? OLEDStyle.dndActiveBG.cgColor : idleBG
                btn.contentTintColor = dnd ? OLEDStyle.violet : OLEDStyle.textPrimary
            default:
                btn.image = OLEDStyle.symbol(act.symbol, size: 12.5, weight: .medium)
                btn.layer?.backgroundColor = idleBG
                btn.contentTintColor = OLEDStyle.textPrimary
            }
        }
    }

    private func clearArmed() {
        armedResetWorkItem?.cancel()
        armedResetWorkItem = nil
        if armedAction != nil {
            armedAction = nil
            updateClockAndControls()
        }
    }

    @objc private func onTap(_ sender: NSButton) {
        guard sender.tag >= 0, sender.tag < actions.count else { return }
        let act = actions[sender.tag]
        let now = CFAbsoluteTimeGetCurrent()

        // Neighbor anti-graze cooldown: ignore accidental rollover onto a DIFFERENT adjacent button within 320ms
        if let prev = lastTappedAction, prev != act, (now - lastTapTimestamp) < 0.32 {
            return
        }
        lastTapTimestamp = now
        lastTappedAction = act

        // Two-step tap-to-confirm guard for disruptive actions (DND / Lock / Sleep)
        if safeTapGuard && Self.guardedActions.contains(act) {
            if armedAction != act {
                armedAction = act
                updateClockAndControls()
                armedResetWorkItem?.cancel()
                let reset = DispatchWorkItem { [weak self] in
                    self?.clearArmed()
                }
                armedResetWorkItem = reset
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: reset)
                return
            } else {
                clearArmed()
            }
        } else {
            clearArmed()
        }

        QuickActionHelper.perform(act, screenshotMode: screenshotMode) { [weak self] in
            self?.updateClockAndControls()
            NotificationCenter.default.post(name: .touchBarControlsDidMutate, object: nil)
        }
    }
}

// MARK: - 2. Now Playing Widget

final class NowPlayingWidgetView: NSView, LiveTouchWidget {
    private let badgeView = NSView()
    private let iconView = NSImageView()
    private let titleButton = NSButton()
    private let prevBtn = NSButton()
    private let playBtn = NSButton()
    private let nextBtn = NSButton()
    private var lastState: NowPlayingState = .empty

    init(theme: BarTheme, cornerRadius: CGFloat) {
        super.init(frame: .zero)
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        badgeView.wantsLayer = true
        badgeView.layer?.cornerRadius = 4
        badgeView.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.08).cgColor
        badgeView.translatesAutoresizingMaskIntoConstraints = false

        iconView.image = OLEDStyle.symbol("music.note", size: 10.5, weight: .semibold)
        iconView.contentTintColor = OLEDStyle.textSecondary
        iconView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.addSubview(iconView)

        titleButton.isBordered = false
        titleButton.alignment = .left
        titleButton.lineBreakMode = .byTruncatingTail
        titleButton.target = self
        titleButton.action = #selector(onTitleTap)
        titleButton.translatesAutoresizingMaskIntoConstraints = false
        titleButton.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        setupTransport(prevBtn, symbol: "backward.fill", size: 10.5, action: #selector(onPrev))
        setupTransport(playBtn, symbol: "play.fill", size: 12, action: #selector(onPlay))
        setupTransport(nextBtn, symbol: "forward.fill", size: 10.5, action: #selector(onNext))

        for v in [badgeView, titleButton, prevBtn, playBtn, nextBtn] as [NSView] {
            addSubview(v)
        }

        NSLayoutConstraint.activate([
            badgeView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            badgeView.centerYAnchor.constraint(equalTo: centerYAnchor),
            badgeView.widthAnchor.constraint(equalToConstant: 19),
            badgeView.heightAnchor.constraint(equalToConstant: 19),

            iconView.centerXAnchor.constraint(equalTo: badgeView.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),

            titleButton.leadingAnchor.constraint(equalTo: badgeView.trailingAnchor, constant: 6),
            titleButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            titleButton.trailingAnchor.constraint(equalTo: prevBtn.leadingAnchor, constant: -4),

            nextBtn.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -5),
            nextBtn.centerYAnchor.constraint(equalTo: centerYAnchor),
            nextBtn.widthAnchor.constraint(equalToConstant: 23),
            nextBtn.heightAnchor.constraint(equalToConstant: 24),

            playBtn.trailingAnchor.constraint(equalTo: nextBtn.leadingAnchor, constant: -1),
            playBtn.centerYAnchor.constraint(equalTo: centerYAnchor),
            playBtn.widthAnchor.constraint(equalToConstant: 25),
            playBtn.heightAnchor.constraint(equalToConstant: 24),

            prevBtn.trailingAnchor.constraint(equalTo: playBtn.leadingAnchor, constant: -1),
            prevBtn.centerYAnchor.constraint(equalTo: centerYAnchor),
            prevBtn.widthAnchor.constraint(equalToConstant: 23),
            prevBtn.heightAnchor.constraint(equalToConstant: 24),
        ])

        applyState(.empty)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupTransport(_ btn: NSButton, symbol: String, size: CGFloat, action: Selector) {
        btn.isBordered = false
        btn.image = OLEDStyle.symbol(symbol, size: size, weight: .semibold)
        btn.contentTintColor = OLEDStyle.textPrimary
        btn.target = self
        btn.action = action
        btn.translatesAutoresizingMaskIntoConstraints = false
    }

    func updateMedia(_ state: NowPlayingState) {
        guard state != lastState else { return }
        lastState = state
        applyState(state)
    }

    private func applyState(_ state: NowPlayingState) {
        let hasTrack = !state.title.isEmpty
        badgeView.layer?.backgroundColor = (
            state.isPlaying
                ? OLEDStyle.pink.withAlphaComponent(0.22)
                : NSColor(calibratedWhite: 1.0, alpha: 0.08)
        ).cgColor
        iconView.contentTintColor = state.isPlaying ? OLEDStyle.pink : OLEDStyle.textSecondary
        titleButton.attributedTitle = NSAttributedString(
            string: state.displayText,
            attributes: [
                .foregroundColor: hasTrack ? OLEDStyle.textPrimary : OLEDStyle.textSecondary,
                .font: NSFont.systemFont(ofSize: 11.5, weight: hasTrack ? .medium : .regular),
            ]
        )
        playBtn.image = OLEDStyle.symbol(state.isPlaying ? "pause.fill" : "play.fill", size: 12, weight: .semibold)
    }

    @objc private func onTitleTap() { MediaController.shared.activatePlayingApp() }
    @objc private func onPrev() { MediaController.shared.previousTrack() }
    @objc private func onPlay() { MediaController.shared.togglePlayPause() }
    @objc private func onNext() { MediaController.shared.nextTrack() }
}

// MARK: - 3. Micro-Telemetry Widget (CPU Sparkline + MEM Bar + Stacked Net)

final class TelemetryWidgetView: NSView, LiveTouchWidget {
    private let item: WidgetItem
    private let cpuValLabel = NSTextField(labelWithString: "CPU 0%")
    private let cpuSpark = MiniSparklineView()
    private let memValLabel = NSTextField(labelWithString: "MEM 0%")
    private let memBar = MiniBarMeterView()
    private let netDownLabel = NSTextField(labelWithString: "↓0B")
    private let netUpLabel = NSTextField(labelWithString: "↑0B")
    private let tapButton = NSButton()

    init(item: WidgetItem, theme: BarTheme, cornerRadius: CGFloat) {
        self.item = item
        super.init(frame: .zero)
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.distribution = .fill
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        let monoSmall = NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold)
        let netFont = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .medium)

        var addedAny = false
        if item.showCPU {
            let box = NSView()
            box.translatesAutoresizingMaskIntoConstraints = false
            cpuValLabel.font = monoSmall
            cpuValLabel.textColor = OLEDStyle.textPrimary
            cpuValLabel.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(cpuValLabel)

            if item.showCPUSparkline {
                cpuSpark.translatesAutoresizingMaskIntoConstraints = false
                box.addSubview(cpuSpark)
                NSLayoutConstraint.activate([
                    cpuValLabel.topAnchor.constraint(equalTo: box.topAnchor, constant: 1),
                    cpuValLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    cpuValLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),

                    cpuSpark.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    cpuSpark.trailingAnchor.constraint(equalTo: box.trailingAnchor),
                    cpuSpark.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -2),
                    cpuSpark.heightAnchor.constraint(equalToConstant: 8),
                    box.widthAnchor.constraint(greaterThanOrEqualToConstant: 58),
                    box.heightAnchor.constraint(equalToConstant: 24),
                ])
            } else {
                NSLayoutConstraint.activate([
                    cpuValLabel.centerYAnchor.constraint(equalTo: box.centerYAnchor),
                    cpuValLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    cpuValLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),
                    box.widthAnchor.constraint(greaterThanOrEqualToConstant: 50),
                    box.heightAnchor.constraint(equalToConstant: 24),
                ])
            }
            stack.addArrangedSubview(box)
            addedAny = true
        }

        if item.showMemory {
            if addedAny { stack.addArrangedSubview(makeDivider()) }
            let box = NSView()
            box.translatesAutoresizingMaskIntoConstraints = false
            memValLabel.font = monoSmall
            memValLabel.textColor = OLEDStyle.textPrimary
            memValLabel.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(memValLabel)

            if item.showMemoryBar {
                memBar.translatesAutoresizingMaskIntoConstraints = false
                box.addSubview(memBar)
                NSLayoutConstraint.activate([
                    memValLabel.topAnchor.constraint(equalTo: box.topAnchor, constant: 1),
                    memValLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    memValLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),

                    memBar.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    memBar.trailingAnchor.constraint(equalTo: box.trailingAnchor),
                    memBar.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -3),
                    memBar.heightAnchor.constraint(equalToConstant: 3.5),
                    box.widthAnchor.constraint(greaterThanOrEqualToConstant: 58),
                    box.heightAnchor.constraint(equalToConstant: 24),
                ])
            } else {
                NSLayoutConstraint.activate([
                    memValLabel.centerYAnchor.constraint(equalTo: box.centerYAnchor),
                    memValLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
                    memValLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),
                    box.widthAnchor.constraint(greaterThanOrEqualToConstant: 52),
                    box.heightAnchor.constraint(equalToConstant: 24),
                ])
            }
            stack.addArrangedSubview(box)
            addedAny = true
        }

        if item.showNetwork {
            if addedAny { stack.addArrangedSubview(makeDivider()) }
            let netBox = NSView()
            netBox.translatesAutoresizingMaskIntoConstraints = false
            netDownLabel.font = netFont
            netDownLabel.textColor = OLEDStyle.cyan
            netDownLabel.alignment = .right
            netDownLabel.translatesAutoresizingMaskIntoConstraints = false

            netUpLabel.font = netFont
            netUpLabel.textColor = OLEDStyle.violet
            netUpLabel.alignment = .right
            netUpLabel.translatesAutoresizingMaskIntoConstraints = false

            netBox.addSubview(netDownLabel)
            netBox.addSubview(netUpLabel)
            NSLayoutConstraint.activate([
                netDownLabel.topAnchor.constraint(equalTo: netBox.topAnchor, constant: 1),
                netDownLabel.leadingAnchor.constraint(equalTo: netBox.leadingAnchor),
                netDownLabel.trailingAnchor.constraint(equalTo: netBox.trailingAnchor),

                netUpLabel.bottomAnchor.constraint(equalTo: netBox.bottomAnchor, constant: -1),
                netUpLabel.leadingAnchor.constraint(equalTo: netBox.leadingAnchor),
                netUpLabel.trailingAnchor.constraint(equalTo: netBox.trailingAnchor),
                netBox.widthAnchor.constraint(greaterThanOrEqualToConstant: 50),
                netBox.heightAnchor.constraint(equalToConstant: 24),
            ])
            stack.addArrangedSubview(netBox)
        }

        tapButton.isBordered = false
        tapButton.isTransparent = true
        tapButton.title = ""
        tapButton.target = self
        tapButton.action = #selector(openActivityMonitor)
        tapButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(tapButton)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -9),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),

            tapButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            tapButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            tapButton.topAnchor.constraint(equalTo: topAnchor),
            tapButton.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func makeDivider() -> NSView {
        let v = NSView()
        v.wantsLayer = true
        v.layer?.backgroundColor = OLEDStyle.divider.cgColor
        v.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            v.widthAnchor.constraint(equalToConstant: 1),
            v.heightAnchor.constraint(equalToConstant: 15),
        ])
        return v
    }

    func updateTelemetry(_ s: TelemetrySnapshot) {
        if item.showCPU {
            let pct = Int(s.cpuPercent.rounded())
            let color = s.cpuPercent >= 80 ? OLEDStyle.red : (s.cpuPercent >= 50 ? OLEDStyle.amber : OLEDStyle.green)
            cpuValLabel.attributedStringValue = makeMetricString(prefix: "CPU ", value: "\(pct)%", valueColor: s.cpuPercent >= 50 ? color : OLEDStyle.textPrimary)
            if item.showCPUSparkline {
                cpuSpark.update(samples: s.cpuHistory, color: color)
            }
        }
        if item.showMemory {
            let pct = Int(s.memoryPercent.rounded())
            let color = s.memoryPercent >= 85 ? OLEDStyle.red : (s.memoryPercent >= 70 ? OLEDStyle.amber : OLEDStyle.cyan)
            memValLabel.attributedStringValue = makeMetricString(prefix: "MEM ", value: "\(pct)%", valueColor: s.memoryPercent >= 70 ? color : OLEDStyle.textPrimary)
            if item.showMemoryBar {
                memBar.update(fraction: s.memoryPercent / 100.0, color: color)
            }
        }
        if item.showNetwork {
            netDownLabel.stringValue = "↓\(SystemTelemetry.formatSpeed(s.downloadBytesPerSec))"
            netUpLabel.stringValue = "↑\(SystemTelemetry.formatSpeed(s.uploadBytesPerSec))"
        }
    }

    private func makeMetricString(prefix: String, value: String, valueColor: NSColor) -> NSAttributedString {
        let out = NSMutableAttributedString(
            string: prefix,
            attributes: [
                .font: NSFont.systemFont(ofSize: 9.5, weight: .medium),
                .foregroundColor: OLEDStyle.textSecondary,
            ]
        )
        out.append(NSAttributedString(
            string: value,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold),
                .foregroundColor: valueColor,
            ]
        ))
        return out
    }

    @objc private func openActivityMonitor() {
        let url = URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}

// MARK: - 4. Battery & Power Widget

final class BatteryWidgetView: NSView, LiveTouchWidget {
    private let showWatts: Bool
    private let iconView = NSImageView()
    private let label = NSTextField(labelWithString: "100%")

    init(item: WidgetItem, theme: BarTheme, cornerRadius: CGFloat) {
        self.showWatts = item.showBatteryWatts
        super.init(frame: .zero)
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        iconView.image = OLEDStyle.symbol("battery.100", size: 12, weight: .medium)
        iconView.contentTintColor = OLEDStyle.green
        iconView.translatesAutoresizingMaskIntoConstraints = false

        label.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
        label.textColor = OLEDStyle.textPrimary
        label.alignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView(views: [iconView, label])
        stack.orientation = .horizontal
        stack.spacing = 4
        stack.alignment = .centerY
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func updateTelemetry(_ s: TelemetrySnapshot) {
        let sym: String
        let tint: NSColor
        if s.isCharging || s.externalConnected {
            sym = "bolt.fill"
            tint = OLEDStyle.green
        } else if s.batteryPercent <= 15 {
            sym = "battery.25"
            tint = OLEDStyle.red
        } else if s.batteryPercent <= 35 {
            sym = "battery.25"
            tint = OLEDStyle.amber
        } else if s.batteryPercent <= 70 {
            sym = "battery.50"
            tint = OLEDStyle.textPrimary
        } else {
            sym = "battery.100"
            tint = OLEDStyle.green
        }
        iconView.image = OLEDStyle.symbol(sym, size: 11.5, weight: .semibold)
        iconView.contentTintColor = tint

        if showWatts && s.batteryWatts >= 1.0 {
            label.stringValue = String(format: "%d%% · %.0fW", s.batteryPercent, s.batteryWatts)
        } else {
            label.stringValue = "\(s.batteryPercent)%"
        }
    }
}

// MARK: - 5. Direct-Touch Mini Slider (Volume & Brightness)

final class TouchSliderWidgetView: NSView, LiveTouchWidget {
    enum Mode { case volume, brightness }

    private let mode: Mode
    private let iconButton = NSButton()
    private let trackView = NSView()
    private let fillView = NSView()
    private let thumbView = NSView()
    private var currentValue: Float = 0.5
    private var isDragging = false

    private var trackRect: NSRect {
        let trackX: CGFloat = 34
        let rightPad: CGFloat = 11
        let trackW = max(bounds.width - trackX - rightPad, 10)
        let trackH: CGFloat = 5
        return NSRect(x: trackX, y: (bounds.height - trackH) / 2, width: trackW, height: trackH)
    }

    init(mode: Mode, theme: BarTheme, cornerRadius: CGFloat) {
        self.mode = mode
        super.init(frame: .zero)
        allowedTouchTypes = [.direct]
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        iconButton.isBordered = false
        iconButton.image = OLEDStyle.symbol(mode == .volume ? "speaker.wave.2.fill" : "sun.max.fill", size: 12, weight: .medium)
        iconButton.contentTintColor = mode == .volume ? OLEDStyle.cyan : OLEDStyle.amber
        iconButton.target = self
        iconButton.action = #selector(onIconTap)

        trackView.wantsLayer = true
        trackView.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor
        trackView.layer?.cornerRadius = 2.5

        fillView.wantsLayer = true
        fillView.layer?.backgroundColor = (mode == .volume ? OLEDStyle.cyan : OLEDStyle.amber).cgColor
        fillView.layer?.cornerRadius = 2.5

        thumbView.wantsLayer = true
        thumbView.layer?.backgroundColor = NSColor.white.cgColor
        thumbView.layer?.cornerRadius = 5
        thumbView.layer?.shadowColor = NSColor.black.cgColor
        thumbView.layer?.shadowOpacity = 0.45
        thumbView.layer?.shadowRadius = 2
        thumbView.layer?.shadowOffset = .zero

        addSubview(iconButton)
        addSubview(trackView)
        addSubview(fillView)
        addSubview(thumbView)

        updateClockAndControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        syncSliderGeometry()
    }

    func updateClockAndControls() {
        guard !isDragging else { return }
        switch mode {
        case .volume:
            let muted = AudioController.shared.isMuted()
            currentValue = muted ? 0 : AudioController.shared.getVolume()
            iconButton.image = OLEDStyle.symbol(muted ? "speaker.slash.fill" : "speaker.wave.2.fill", size: 12)
            iconButton.contentTintColor = muted ? OLEDStyle.red : OLEDStyle.cyan
            fillView.layer?.backgroundColor = (muted ? OLEDStyle.red : OLEDStyle.cyan).cgColor
        case .brightness:
            currentValue = NativeBridge.getMainDisplayBrightness()
            iconButton.contentTintColor = OLEDStyle.amber
            fillView.layer?.backgroundColor = OLEDStyle.amber.cgColor
        }
        syncSliderGeometry()
    }

    private func syncSliderGeometry() {
        let h = bounds.height
        iconButton.frame = NSRect(x: 5, y: (h - 22) / 2, width: 20, height: 22)

        let tr = trackRect
        trackView.frame = tr

        let progress = CGFloat(min(max(currentValue, 0), 1))
        let fillW = tr.width * progress
        fillView.frame = NSRect(x: tr.minX, y: tr.minY, width: fillW, height: tr.height)
        fillView.isHidden = fillW < 0.5

        let thumbSize: CGFloat = 10
        let thumbCenterX = tr.minX + fillW
        thumbView.frame = NSRect(
            x: thumbCenterX - thumbSize / 2,
            y: (h - thumbSize) / 2,
            width: thumbSize,
            height: thumbSize
        )
    }

    private func scrub(at pointInSelf: NSPoint) {
        let tr = trackRect
        let val = Float(min(max((pointInSelf.x - tr.minX) / max(tr.width, 1), 0), 1))
        currentValue = val
        syncSliderGeometry()
        switch mode {
        case .volume:
            AudioController.shared.setVolume(val)
            NotificationCenter.default.post(name: .touchBarControlsDidMutate, object: nil)
        case .brightness:
            NativeBridge.setMainDisplayBrightness(val)
        }
    }

    override func touchesBegan(with event: NSEvent) {
        guard let touch = event.touches(matching: .began, in: self).first else { return }
        let pt = touch.location(in: self)
        if pt.x > 26 {
            isDragging = true
            scrub(at: pt)
        }
    }

    override func touchesMoved(with event: NSEvent) {
        guard let touch = event.touches(matching: .moved, in: self).first else { return }
        isDragging = true
        scrub(at: touch.location(in: self))
    }

    override func touchesEnded(with event: NSEvent) { isDragging = false }
    override func touchesCancelled(with event: NSEvent) { isDragging = false }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        if pt.x > 26 {
            isDragging = true
            scrub(at: pt)
        } else {
            super.mouseDown(with: event)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        isDragging = true
        scrub(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) { isDragging = false }

    @objc private func onIconTap() {
        switch mode {
        case .volume:
            AudioController.shared.toggleMute()
            NotificationCenter.default.post(name: .touchBarControlsDidMutate, object: nil)
        case .brightness:
            let next: Float = currentValue > 0.6 ? 0.35 : 0.85
            NativeBridge.setMainDisplayBrightness(next)
        }
        updateClockAndControls()
    }
}

// MARK: - 6. App Dock Widget

final class AppDockWidgetView: NSView, LiveTouchWidget {
    private let appPaths: [String]
    private var runningDots: [(path: String, dot: NSView)] = []

    init(item: WidgetItem, theme: BarTheme, cornerRadius: CGFloat) {
        self.appPaths = item.appPaths.isEmpty ? WidgetItem.defaultAppPaths() : item.appPaths
        super.init(frame: .zero)
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),
        ])

        for (idx, path) in appPaths.enumerated() {
            let slot = NSView()
            slot.translatesAutoresizingMaskIntoConstraints = false

            let btn = NSButton(title: "", target: self, action: #selector(onOpenApp(_:)))
            btn.tag = idx
            btn.isBordered = false
            btn.translatesAutoresizingMaskIntoConstraints = false
            let raw = NSWorkspace.shared.icon(forFile: path)
            raw.size = NSSize(width: 18, height: 18)
            btn.image = raw
            btn.imageScaling = .scaleProportionallyDown

            let dot = NSView()
            dot.wantsLayer = true
            dot.layer?.cornerRadius = 1.5
            dot.layer?.backgroundColor = OLEDStyle.blue.cgColor
            dot.isHidden = true
            dot.translatesAutoresizingMaskIntoConstraints = false

            slot.addSubview(btn)
            slot.addSubview(dot)
            NSLayoutConstraint.activate([
                btn.centerXAnchor.constraint(equalTo: slot.centerXAnchor),
                btn.centerYAnchor.constraint(equalTo: slot.centerYAnchor, constant: -1),
                btn.widthAnchor.constraint(equalTo: slot.widthAnchor),
                btn.heightAnchor.constraint(equalTo: slot.heightAnchor),

                dot.centerXAnchor.constraint(equalTo: slot.centerXAnchor),
                dot.bottomAnchor.constraint(equalTo: slot.bottomAnchor, constant: -0.5),
                dot.widthAnchor.constraint(equalToConstant: 3),
                dot.heightAnchor.constraint(equalToConstant: 3),
            ])

            stack.addArrangedSubview(slot)
            runningDots.append((path: URL(fileURLWithPath: path).standardizedFileURL.path, dot: dot))
        }
        updateClockAndControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func updateClockAndControls() {
        let runningURLs = Set(
            NSWorkspace.shared.runningApplications
                .compactMap { $0.bundleURL?.standardizedFileURL.path }
        )
        for entry in runningDots {
            entry.dot.isHidden = !runningURLs.contains(entry.path)
        }
    }

    @objc private func onOpenApp(_ sender: NSButton) {
        guard sender.tag >= 0, sender.tag < appPaths.count else { return }
        let url = URL(fileURLWithPath: appPaths[sender.tag])
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}

// MARK: - 7. Clock Widget

final class ClockWidgetView: NSButton, LiveTouchWidget {
    private var showDate: Bool
    private var showWeekday: Bool
    private var showSeconds: Bool
    private let dateFormatter = DateFormatter()

    init(item: WidgetItem, theme: BarTheme, cornerRadius: CGFloat) {
        self.showDate = item.showDate
        self.showWeekday = item.showWeekday
        self.showSeconds = item.showSeconds
        super.init(frame: .zero)
        isBordered = false
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)
        dateFormatter.locale = Locale(identifier: "zh_CN")
        rebuildFormat()
        target = self
        action = #selector(onTap)
        updateClockAndControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func rebuildFormat() {
        var parts: [String] = []
        if showDate { parts.append("MM/dd") }
        if showWeekday { parts.append("EEE") }
        parts.append(showSeconds ? "HH:mm:ss" : "HH:mm")
        dateFormatter.dateFormat = parts.joined(separator: " ")
    }

    func updateClockAndControls() {
        let text = dateFormatter.string(from: Date()).replacingOccurrences(of: "星期", with: "周")
        attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .foregroundColor: OLEDStyle.textPrimary,
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            ]
        )
    }

    @objc private func onTap() {
        showSeconds.toggle()
        rebuildFormat()
        updateClockAndControls()
    }
}

// MARK: - 8. Shell Script Widget

final class ShellScriptWidgetView: NSButton, LiveTouchWidget {
    private let command: String
    private let interval: TimeInterval
    private var lastRun: CFAbsoluteTime = 0
    private static let queue = DispatchQueue(label: "com.serein.touchbarstudio.shell", qos: .utility)

    init(item: WidgetItem, theme: BarTheme, cornerRadius: CGFloat) {
        self.command = item.shellCommand
        self.interval = max(2.0, item.shellInterval)
        super.init(frame: .zero)
        isBordered = false
        lineBreakMode = .byTruncatingTail
        OLEDStyle.applyContainerStyle(self, theme: theme, cornerRadius: cornerRadius)
        target = self
        action = #selector(forceRefresh)
        setText(item.shellLabel)
        runCommandIfNeeded(force: true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func updateClockAndControls() {
        runCommandIfNeeded(force: false)
    }

    @objc private func forceRefresh() {
        runCommandIfNeeded(force: true)
    }

    private func setText(_ text: String) {
        let trimmed = String(text.prefix(32))
        attributedTitle = NSAttributedString(
            string: trimmed.isEmpty ? "…" : trimmed,
            attributes: [
                .foregroundColor: OLEDStyle.textPrimary,
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
            ]
        )
    }

    private func runCommandIfNeeded(force: Bool) {
        let now = CFAbsoluteTimeGetCurrent()
        guard force || (now - lastRun >= interval) else { return }
        lastRun = now
        let cmd = command
        Self.queue.async { [weak self] in
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/bin/zsh")
            p.arguments = ["-c", cmd]
            let pipe = Pipe()
            p.standardOutput = pipe
            p.standardError = Pipe()
            guard (try? p.run()) != nil else { return }
            let deadline = Date().addingTimeInterval(1.5)
            while p.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.03) }
            if p.isRunning { p.terminate(); return }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let out = String(data: data, encoding: .utf8)?
                .components(separatedBy: .newlines).first?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            DispatchQueue.main.async { self?.setText(out) }
        }
    }
}

// MARK: - Single Full-Width Touch Bar Canvas Host

@MainActor
final class TouchBarCanvasView: NSView {
    private var liveWidgets: [any LiveTouchWidget] = []
    private var fixedWidth: CGFloat = 1085

    override var intrinsicContentSize: NSSize {
        NSSize(width: fixedWidth, height: OLEDStyle.barHeight)
    }

    func rebuild(config: LayoutConfigData, resolvedWidths: [UUID: CGFloat], totalWidth: CGFloat) {
        fixedWidth = totalWidth
        subviews.forEach { $0.removeFromSuperview() }
        liveWidgets.removeAll()

        wantsLayer = true
        if config.theme == .hud {
            layer?.backgroundColor = OLEDStyle.hudBG.cgColor
            layer?.cornerRadius = CGFloat(config.cornerRadius)
            layer?.borderWidth = 0.5
            layer?.borderColor = OLEDStyle.hairline.cgColor
        } else {
            layer?.backgroundColor = NSColor.clear.cgColor
            layer?.cornerRadius = 0
            layer?.borderWidth = 0
        }

        let gap = config.theme == .hud ? 0 : CGFloat(config.spacing)
        let radius = CGFloat(config.cornerRadius)
        var xCursor: CGFloat = 0

        for (idx, item) in config.widgets.enumerated() {
            let w = max(10, resolvedWidths[item.id] ?? CGFloat(item.width))
            if config.theme == .hud && idx > 0 {
                let div = NSView(frame: NSRect(x: xCursor - 0.5, y: 7, width: 1, height: 16))
                div.wantsLayer = true
                div.layer?.backgroundColor = OLEDStyle.divider.cgColor
                addSubview(div)
            }

            let widgetView = makeView(for: item, theme: config.theme, screenshotMode: config.screenshotMode, cornerRadius: radius)
            widgetView.frame = NSRect(x: xCursor, y: 1, width: w, height: OLEDStyle.pillHeight)
            addSubview(widgetView)

            if let live = widgetView as? (any LiveTouchWidget) {
                liveWidgets.append(live)
            }
            xCursor += w + gap
        }

        invalidateIntrinsicContentSize()
    }

    private func makeView(for item: WidgetItem, theme: BarTheme, screenshotMode: ScreenshotMode, cornerRadius: CGFloat) -> NSView {
        switch item.kind {
        case .quickActions:
            return QuickActionsWidgetView(item: item, theme: theme, screenshotMode: screenshotMode, cornerRadius: cornerRadius)
        case .nowPlaying:
            return NowPlayingWidgetView(theme: theme, cornerRadius: cornerRadius)
        case .telemetry:
            return TelemetryWidgetView(item: item, theme: theme, cornerRadius: cornerRadius)
        case .battery:
            return BatteryWidgetView(item: item, theme: theme, cornerRadius: cornerRadius)
        case .volumeSlider:
            return TouchSliderWidgetView(mode: .volume, theme: theme, cornerRadius: cornerRadius)
        case .brightnessSlider:
            return TouchSliderWidgetView(mode: .brightness, theme: theme, cornerRadius: cornerRadius)
        case .appDock:
            return AppDockWidgetView(item: item, theme: theme, cornerRadius: cornerRadius)
        case .clock:
            return ClockWidgetView(item: item, theme: theme, cornerRadius: cornerRadius)
        case .shellScript:
            return ShellScriptWidgetView(item: item, theme: theme, cornerRadius: cornerRadius)
        case .spacer:
            return NSView()
        }
    }

    func pushTelemetry(_ snapshot: TelemetrySnapshot) {
        for w in liveWidgets { w.updateTelemetry(snapshot) }
    }

    func pushMedia(_ state: NowPlayingState) {
        for w in liveWidgets { w.updateMedia(state) }
    }

    func pushClockAndControls() {
        for w in liveWidgets { w.updateClockAndControls() }
    }
}
