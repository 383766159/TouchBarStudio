import AppKit

@MainActor
final class TouchBarManager: NSObject, NSTouchBarDelegate {
    private enum ItemID {
        static let tray = NSTouchBarItem.Identifier("com.serein.touchbarstudio.tray")
        static let canvas = NSTouchBarItem.Identifier("com.serein.touchbarstudio.canvas")
    }

    private var touchBar: NSTouchBar?
    private var trayItem: NSCustomTouchBarItem?
    private let canvasView = TouchBarCanvasView()

    private let telemetry = SystemTelemetry()
    private var currentConfig: LayoutConfigData = StudioStore.shared.config
    private var fastTimer: Timer?
    private var mediaTickCount = 0

    override init() {
        super.init()
        setupObservers()
    }

    func start() {
        NativeBridge.setShowsCloseBoxWhenFrontMost(false)
        setupTrayItemIfNeeded()
        applyConfig(StudioStore.shared.config)
        startTimer()
    }

    func stop() {
        fastTimer?.invalidate()
        fastTimer = nil
        dismiss()
        if let tray = trayItem {
            NativeBridge.setControlStripPresence(ItemID.tray, present: false)
            NSTouchBarItem.removeSystemTrayItem(tray)
            trayItem = nil
        }
    }

    func applyConfig(_ config: LayoutConfigData) {
        let needsRepresent = (touchBar == nil)
            || (config.isEnabled != currentConfig.isEnabled)
            || (config.fullWidth != currentConfig.fullWidth)

        currentConfig = config

        guard config.isEnabled else {
            dismiss()
            return
        }

        let targetW = StudioStore.shared.targetCanvasWidth
        let widths = StudioStore.shared.resolvedWidths(for: targetW)
        canvasView.rebuild(config: config, resolvedWidths: widths, totalWidth: targetW)
        tickOnce(forceMedia: true)

        if needsRepresent {
            presentBar(fullWidth: config.fullWidth)
        }
    }

    func reassert() {
        guard currentConfig.isEnabled else { return }
        presentBar(fullWidth: currentConfig.fullWidth)
    }

    private func presentBar(fullWidth: Bool) {
        dismiss()
        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [ItemID.canvas]
        touchBar = bar

        NativeBridge.setShowsCloseBoxWhenFrontMost(false)
        NSTouchBar.presentSystemModalTouchBar(
            bar,
            placement: fullWidth ? 1 : 0,
            systemTrayItemIdentifier: ItemID.tray
        )
    }

    private func dismiss() {
        if let bar = touchBar {
            NSTouchBar.dismissSystemModalTouchBar(bar)
            touchBar = nil
        }
    }

    private func setupTrayItemIfNeeded() {
        guard trayItem == nil else { return }
        let item = NSCustomTouchBarItem(identifier: ItemID.tray)
        let btn = NSButton(title: "", target: self, action: #selector(onTrayTapped))
        btn.isBordered = false
        btn.image = OLEDStyle.symbol("menubar.rectangle", size: 15, weight: .medium)
        btn.contentTintColor = .white
        item.view = btn
        trayItem = item
        NSTouchBarItem.addSystemTrayItem(item)
        NativeBridge.setControlStripPresence(ItemID.tray, present: true)
    }

    @objc private func onTrayTapped() {
        StudioStore.shared.config.isEnabled.toggle()
    }

    // MARK: - NSTouchBarDelegate

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard identifier == ItemID.canvas else { return nil }
        let item = NSCustomTouchBarItem(identifier: identifier)
        item.view = canvasView
        return item
    }

    // MARK: - Single Low-Overhead Coalesced Timer

    private func startTimer() {
        fastTimer?.invalidate()
        let t = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tickOnce(forceMedia: false)
            }
        }
        t.tolerance = 0.25
        RunLoop.main.add(t, forMode: .common)
        fastTimer = t
    }

    private func tickOnce(forceMedia: Bool) {
        guard currentConfig.isEnabled else { return }

        // Only poll subsystems that are actually placed on the bar!
        var needCPU = false
        var needMem = false
        var needNet = false
        var needBat = false
        var needMedia = false

        for w in currentConfig.widgets {
            switch w.kind {
            case .telemetry:
                if w.showCPU { needCPU = true }
                if w.showMemory { needMem = true }
                if w.showNetwork { needNet = true }
            case .battery:
                needBat = true
            case .nowPlaying:
                needMedia = true
            default:
                break
            }
        }

        if needCPU || needMem || needNet || needBat {
            let snap = telemetry.sample(needCPU: needCPU, needMemory: needMem, needNet: needNet, needBattery: needBat)
            canvasView.pushTelemetry(snap)
        }
        canvasView.pushClockAndControls()

        if needMedia {
            mediaTickCount += 1
            if forceMedia || mediaTickCount % 2 == 0 {
                MediaController.shared.fetchNowPlaying { [weak self] state in
                    Task { @MainActor in
                        self?.canvasView.pushMedia(state)
                    }
                }
            }
        }
    }

    private func setupObservers() {
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(onWake), name: NSWorkspace.didWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(onWake), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onControlsMutated),
            name: .touchBarControlsDidMutate,
            object: nil
        )
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(onWake),
            name: Notification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )
    }

    @objc private func onControlsMutated() {
        canvasView.pushClockAndControls()
    }

    @objc private func onWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.reassert()
        }
    }
}
