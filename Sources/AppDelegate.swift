import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private let touchBarManager = TouchBarManager()

    /// Lazily created on demand and explicitly set to nil on window close to free all SwiftUI memory
    private var editorWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()

        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "--snapshot"), idx + 1 < args.count {
            captureEditorSnapshot(to: args[idx + 1])
            return
        }

        setupStatusItem()

        StudioStore.shared.onConfigApplied = { [weak self] cfg in
            self?.touchBarManager.applyConfig(cfg)
        }
        touchBarManager.start()

        // Open Studio Editor on interactive launch so user can customize right away
        if !args.contains("--background") {
            openStudioEditor()
        }
    }

    private func captureEditorSnapshot(to path: String) {
        openStudioEditor()
        guard let win = editorWindow, let targetView = win.contentView?.superview ?? win.contentView else {
            NSApp.terminate(nil)
            return
        }
        win.layoutIfNeeded()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let bounds = targetView.bounds
            let scale: CGFloat = 2.0
            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(bounds.width * scale),
                pixelsHigh: Int(bounds.height * scale),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) else {
                NSApp.terminate(nil)
                return
            }
            rep.size = bounds.size
            targetView.cacheDisplay(in: bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: path), options: .atomic)
            }
            NSApp.terminate(nil)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        touchBarManager.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openStudioEditor() }
        return true
    }

    // MARK: - Native macOS Main Menu (Enables Cmd+C/V/X/A/W/Q in Editor TextFields)

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "TouchBar Studio")
        appMenu.addItem(withTitle: "关于 TouchBar Studio", action: #selector(showAboutPanel), keyEquivalent: "")
        appMenu.addItem(.separator())
        let prefs = NSMenuItem(title: "打开布局编辑器…", action: #selector(openStudioEditor), keyEquivalent: ",")
        prefs.target = self
        appMenu.addItem(prefs)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 TouchBar Studio", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 TouchBar Studio", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let winMenuItem = NSMenuItem()
        let winMenu = NSMenu(title: "窗口")
        winMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winMenuItem.submenu = winMenu
        mainMenu.addItem(winMenuItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Crisp Custom Template Menu Bar Icon

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = makeMenuBarTemplateIcon()
            button.toolTip = "TouchBar Studio"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    private func makeMenuBarTemplateIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: false) { _ in
            let outer = NSBezierPath(roundedRect: NSRect(x: 1, y: 4, width: 16, height: 10), xRadius: 3, yRadius: 3)
            outer.lineWidth = 1.4
            NSColor.black.setStroke()
            outer.stroke()

            // Three crisp bento micro-pills inside the Touch Bar silhouette
            let p1 = NSBezierPath(roundedRect: NSRect(x: 3.2, y: 6.8, width: 3.0, height: 4.4), xRadius: 1.0, yRadius: 1.0)
            let p2 = NSBezierPath(roundedRect: NSRect(x: 7.2, y: 6.8, width: 4.4, height: 4.4), xRadius: 1.0, yRadius: 1.0)
            let p3 = NSBezierPath(roundedRect: NSRect(x: 12.5, y: 6.8, width: 2.3, height: 4.4), xRadius: 1.0, yRadius: 1.0)
            NSColor.black.setFill()
            p1.fill()
            p2.fill()
            p3.fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    // MARK: - Studio Editor Window Lifecycle (Zero Memory Leak When Closed)

    @objc func openStudioEditor() {
        if let win = editorWindow {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            return
        }

        let hosting = NSHostingController(rootView: StudioEditorView())
        let win = NSWindow(contentViewController: hosting)
        win.title = "TouchBar Studio"
        win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        win.titlebarAppearsTransparent = true
        win.titleVisibility = .hidden
        win.isMovableByWindowBackground = true
        win.backgroundColor = NSColor(calibratedRed: 0.062, green: 0.065, blue: 0.078, alpha: 1.0)
        win.setContentSize(NSSize(width: 940, height: 660))
        win.minSize = NSSize(width: 880, height: 620)
        win.center()
        win.isReleasedWhenClosed = false
        win.delegate = self

        editorWindow = win
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let win = notification.object as? NSWindow, win == editorWindow else { return }
        // Completely release SwiftUI hosting controller & window backing store for low background RAM
        win.contentViewController = nil
        editorWindow = nil
        NSApp.setActivationPolicy(.accessory)
    }

    // MARK: - Menu Bar Dropdown

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = StudioStore.shared

        let openItem = NSMenuItem(title: "打开 TouchBar Studio 编辑器…", action: #selector(openStudioEditor), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())

        let toggleItem = NSMenuItem(
            title: store.config.isEnabled ? "隐藏 Touch Bar 状态栏" : "显示 Touch Bar 状态栏",
            action: #selector(toggleEnabled),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        let reassertItem = NSMenuItem(title: "重新拉起 Touch Bar", action: #selector(reassertBar), keyEquivalent: "r")
        reassertItem.target = self
        menu.addItem(reassertItem)

        menu.addItem(.separator())

        let presetRoot = NSMenuItem(title: "切换预设布局", action: nil, keyEquivalent: "")
        let presetSub = NSMenu()
        for p in BuiltinPreset.allCases {
            let item = NSMenuItem(title: p.rawValue, action: #selector(selectPreset(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = p.rawValue
            item.state = store.config.activePresetName == p.rawValue ? .on : .off
            presetSub.addItem(item)
        }
        if !store.config.customPresets.isEmpty {
            presetSub.addItem(.separator())
            for cp in store.config.customPresets {
                let item = NSMenuItem(title: cp.name, action: #selector(selectCustomPreset(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = cp.id.uuidString
                item.state = store.config.activePresetName == cp.name ? .on : .off
                presetSub.addItem(item)
            }
        }
        presetRoot.submenu = presetSub
        menu.addItem(presetRoot)

        let themeRoot = NSMenuItem(title: "视觉风格", action: nil, keyEquivalent: "")
        let themeSub = NSMenu()
        for t in BarTheme.allCases {
            let item = NSMenuItem(title: t.displayName, action: #selector(selectTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = t.rawValue
            item.state = store.config.theme == t ? .on : .off
            themeSub.addItem(item)
        }
        themeRoot.submenu = themeSub
        menu.addItem(themeRoot)

        menu.addItem(.separator())

        let loginItem = NSMenuItem(title: "开机自动启动", action: #selector(toggleLogin), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = store.isLaunchAtLoginEnabled ? .on : .off
        menu.addItem(loginItem)

        let aboutItem = NSMenuItem(title: "关于 TouchBar Studio", action: #selector(showAboutPanel), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 TouchBar Studio", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    @objc private func toggleEnabled() { StudioStore.shared.config.isEnabled.toggle() }
    @objc private func reassertBar() { touchBarManager.reassert() }

    @objc private func selectPreset(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let p = BuiltinPreset(rawValue: raw) {
            StudioStore.shared.applyPreset(p)
        }
    }

    @objc private func selectCustomPreset(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String,
           let id = UUID(uuidString: raw),
           let preset = StudioStore.shared.config.customPresets.first(where: { $0.id == id }) {
            StudioStore.shared.applyCustomPreset(preset)
        }
    }

    @objc private func selectTheme(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let t = BarTheme(rawValue: raw) {
            StudioStore.shared.config.theme = t
        }
    }

    @objc private func toggleLogin() {
        let next = !StudioStore.shared.isLaunchAtLoginEnabled
        StudioStore.shared.setLaunchAtLogin(next)
    }

    @objc private func showAboutPanel() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "TouchBar Studio",
            .applicationVersion: "2.0.0",
            .version: "Build 200",
            .credits: NSAttributedString(
                string: "High-Density macOS Touch Bar Status Bar & Visual Layout Studio\nPure Swift · AppKit + SwiftUI · MIT License",
                attributes: [
                    .font: NSFont.systemFont(ofSize: 11),
                    .foregroundColor: NSColor.secondaryLabelColor,
                ]
            ),
        ])
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
