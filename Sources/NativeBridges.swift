import AppKit
import CoreAudio
import Darwin
import Foundation
import IOKit
import IOKit.ps

// MARK: - Private Frameworks Bridge (DFRFoundation / login / DisplayServices)

enum NativeBridge {
    private typealias SetPresenceFn = @convention(c) (CFString, Bool) -> Void
    private typealias ShowsCloseBoxFn = @convention(c) (Bool) -> Void
    private typealias GetScreenSizeFn = @convention(c) () -> CGSize
    private typealias LockScreenFn = @convention(c) () -> Void
    private typealias GetBrightnessFn = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetBrightnessFn = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let dfrHandle = dlopen(
        "/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation",
        RTLD_LAZY
    )
    private static let loginHandle = dlopen(
        "/System/Library/PrivateFrameworks/login.framework/Versions/Current/login",
        RTLD_LAZY
    )
    private static let displayServicesHandle = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",
        RTLD_LAZY
    )

    static func setShowsCloseBoxWhenFrontMost(_ show: Bool) {
        guard let h = dfrHandle,
              let sym = dlsym(h, "DFRSystemModalShowsCloseBoxWhenFrontMost") else { return }
        unsafeBitCast(sym, to: ShowsCloseBoxFn.self)(show)
    }

    static func setControlStripPresence(_ identifier: NSTouchBarItem.Identifier, present: Bool) {
        guard let h = dfrHandle,
              let sym = dlsym(h, "DFRElementSetControlStripPresenceForIdentifier") else { return }
        unsafeBitCast(sym, to: SetPresenceFn.self)(identifier.rawValue as CFString, present)
    }

    static func touchBarScreenWidth() -> CGFloat {
        guard let h = dfrHandle,
              let sym = dlsym(h, "DFRGetScreenSize") else { return 1085 }
        let size = unsafeBitCast(sym, to: GetScreenSizeFn.self)()
        return size.width > 500 ? size.width : 1085
    }

    static func lockScreenImmediate() {
        guard let h = loginHandle,
              let sym = dlsym(h, "SACLockScreenImmediate") else { return }
        unsafeBitCast(sym, to: LockScreenFn.self)()
    }

    static func getMainDisplayBrightness() -> Float {
        guard let h = displayServicesHandle,
              let sym = dlsym(h, "DisplayServicesGetBrightness") else { return 0.5 }
        var val: Float = 0.5
        _ = unsafeBitCast(sym, to: GetBrightnessFn.self)(CGMainDisplayID(), &val)
        return min(max(val, 0), 1)
    }

    static func setMainDisplayBrightness(_ value: Float) {
        guard let h = displayServicesHandle,
              let sym = dlsym(h, "DisplayServicesSetBrightness") else { return }
        let clamped = min(max(value, 0.02), 1.0)
        _ = unsafeBitCast(sym, to: SetBrightnessFn.self)(CGMainDisplayID(), clamped)
    }
}

// MARK: - Low-Overhead System Telemetry (Zero Subprocesses)

struct TelemetrySnapshot {
    let cpuPercent: Double
    let cpuHistory: [Double]
    let memoryPercent: Double
    let memoryUsedGB: Double
    let memoryTotalGB: Double
    let downloadBytesPerSec: Double
    let uploadBytesPerSec: Double
    let batteryPercent: Int
    let isCharging: Bool
    let externalConnected: Bool
    let batteryWatts: Double
    let timeRemainingMinutes: Int
}

final class SystemTelemetry {
    private var prevCPU = host_cpu_load_info()
    private var hasPrevCPU = false
    private var cpuHistory: [Double] = Array(repeating: 0, count: 24)

    private var prevNetIn: UInt64 = 0
    private var prevNetOut: UInt64 = 0
    private var prevNetTime: CFAbsoluteTime = 0

    private var lastBatteryRead: CFAbsoluteTime = 0
    private var cachedBattery: (pct: Int, charging: Bool, external: Bool, watts: Double, remain: Int) = (100, false, true, 0, -1)

    func sample(needCPU: Bool, needMemory: Bool, needNet: Bool, needBattery: Bool) -> TelemetrySnapshot {
        let cpu = needCPU ? readCPUUsage() : 0
        if needCPU {
            cpuHistory.removeFirst()
            cpuHistory.append(cpu)
        }

        let mem = needMemory ? readMemoryUsage() : (0.0, 0.0, 0.0)
        let net = needNet ? readNetworkSpeed() : (0.0, 0.0)

        if needBattery {
            let now = CFAbsoluteTimeGetCurrent()
            if now - lastBatteryRead >= 4.0 {
                cachedBattery = readBatteryInfo()
                lastBatteryRead = now
            }
        }

        return TelemetrySnapshot(
            cpuPercent: cpu,
            cpuHistory: cpuHistory,
            memoryPercent: mem.0,
            memoryUsedGB: mem.1,
            memoryTotalGB: mem.2,
            downloadBytesPerSec: net.0,
            uploadBytesPerSec: net.1,
            batteryPercent: cachedBattery.pct,
            isCharging: cachedBattery.charging,
            externalConnected: cachedBattery.external,
            batteryWatts: cachedBattery.watts,
            timeRemainingMinutes: cachedBattery.remain
        )
    }

    private func readCPUUsage() -> Double {
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        var info = host_cpu_load_info()
        let result = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        defer {
            prevCPU = info
            hasPrevCPU = true
        }
        guard hasPrevCPU else { return 0 }

        let u = Double(info.cpu_ticks.0 &- prevCPU.cpu_ticks.0)
        let s = Double(info.cpu_ticks.1 &- prevCPU.cpu_ticks.1)
        let i = Double(info.cpu_ticks.2 &- prevCPU.cpu_ticks.2)
        let n = Double(info.cpu_ticks.3 &- prevCPU.cpu_ticks.3)
        let total = u + s + i + n
        guard total > 0 else { return 0 }
        return min(max(((u + s + n) / total) * 100.0, 0), 100)
    }

    private func readMemoryUsage() -> (Double, Double, Double) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        var vm = vm_statistics64()
        let result = withUnsafeMutablePointer(to: &vm) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS, totalBytes > 0 else {
            return (0, 0, totalBytes / 1_073_741_824.0)
        }

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let usedBytes = (
            Double(vm.active_count)
            + Double(vm.wire_count)
            + Double(vm.compressor_page_count)
        ) * Double(pageSize)
        return (
            min(max((usedBytes / totalBytes) * 100.0, 0), 100),
            usedBytes / 1_073_741_824.0,
            totalBytes / 1_073_741_824.0
        )
    }

    private func readNetworkSpeed() -> (Double, Double) {
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPtr) == 0, let first = ifaddrPtr else { return (0, 0) }
        defer { freeifaddrs(ifaddrPtr) }

        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let flags = Int32(current.pointee.ifa_flags)
            if (flags & IFF_UP) != 0,
               (flags & IFF_RUNNING) != 0,
               (flags & IFF_LOOPBACK) == 0,
               let addr = current.pointee.ifa_addr,
               addr.pointee.sa_family == UInt8(AF_LINK),
               let namePtr = current.pointee.ifa_name,
               let dataPtr = current.pointee.ifa_data {
                let name = String(cString: namePtr)
                if name.hasPrefix("en") {
                    let data = dataPtr.assumingMemoryBound(to: if_data.self).pointee
                    totalIn &+= UInt64(data.ifi_ibytes)
                    totalOut &+= UInt64(data.ifi_obytes)
                }
            }
            cursor = current.pointee.ifa_next
        }

        let now = CFAbsoluteTimeGetCurrent()
        defer {
            prevNetIn = totalIn
            prevNetOut = totalOut
            prevNetTime = now
        }
        guard prevNetTime > 0 else { return (0, 0) }
        let dt = now - prevNetTime
        guard dt > 0.1 else { return (0, 0) }
        let dIn = totalIn >= prevNetIn ? Double(totalIn - prevNetIn) / dt : 0
        let dOut = totalOut >= prevNetOut ? Double(totalOut - prevNetOut) / dt : 0
        return (dIn, dOut)
    }

    private func readBatteryInfo() -> (Int, Bool, Bool, Double, Int) {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return (100, false, true, 0, -1) }
        defer { IOObjectRelease(service) }

        var props: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = props?.takeRetainedValue() as? [String: Any] else {
            return (100, false, true, 0, -1)
        }

        let pct = (dict["CurrentCapacity"] as? Int) ?? 100
        let charging = (dict["IsCharging"] as? Bool) ?? false
        let external = (dict["ExternalConnected"] as? Bool) ?? false
        let voltageMV = Double((dict["Voltage"] as? Int) ?? 0)
        let ampMA = Double((dict["InstantAmperage"] as? Int) ?? 0)
        let watts = abs(voltageMV * ampMA) / 1_000_000.0
        let remainRaw = (dict["TimeRemaining"] as? Int) ?? -1
        let remain = (remainRaw > 0 && remainRaw < 2000) ? remainRaw : -1
        return (pct, charging, external, watts, remain)
    }

    static func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            let mb = bytesPerSec / 1_048_576.0
            return mb >= 100 ? String(format: "%.0fM", mb) : String(format: "%.1fM", mb)
        } else if bytesPerSec >= 1024 {
            let kb = bytesPerSec / 1024.0
            return String(format: "%.0fK", kb)
        } else {
            return String(format: "%.0fB", bytesPerSec)
        }
    }
}

// MARK: - CoreAudio Volume & Mute Controller (Zero Subprocesses)

final class AudioController {
    static let shared = AudioController()
    private init() {}

    private func defaultOutputDeviceID() -> AudioDeviceID? {
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        return status == noErr ? deviceID : nil
    }

    func getVolume() -> Float {
        guard let deviceID = defaultOutputDeviceID() else { return 0.5 }
        var vol: Float32 = 0.5
        var size = UInt32(MemoryLayout<Float32>.size)
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &address),
               AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &vol) == noErr {
                return min(max(vol, 0), 1)
            }
        }
        return 0.5
    }

    func setVolume(_ value: Float) {
        guard let deviceID = defaultOutputDeviceID() else { return }
        var vol = Float32(min(max(value, 0), 1))
        let size = UInt32(MemoryLayout<Float32>.size)
        var applied = false
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            var settable: DarwinBoolean = false
            if AudioObjectHasProperty(deviceID, &address),
               AudioObjectIsPropertySettable(deviceID, &address, &settable) == noErr,
               settable.boolValue {
                if AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &vol) == noErr {
                    applied = true
                }
            }
        }
        if applied && vol > 0.01 && isMuted() {
            setMuted(false)
        }
    }

    func isMuted() -> Bool {
        guard let deviceID = defaultOutputDeviceID() else { return false }
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1] {
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &address),
               AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted) == noErr {
                return muted != 0
            }
        }
        return false
    }

    func setMuted(_ mute: Bool) {
        guard let deviceID = defaultOutputDeviceID() else { return }
        let value: UInt32 = mute ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &address) {
                var v = value
                _ = AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &v)
            }
        }
    }

    @discardableResult
    func toggleMute() -> Bool {
        let next = !isMuted()
        setMuted(next)
        return next
    }
}

// MARK: - Quick Actions Helper

enum QuickActionHelper {
    private static let queue = DispatchQueue(label: "com.serein.touchbarstudio.actions", qos: .userInitiated)
    private static var localDNDState = false

    static func perform(_ action: QuickActionType, screenshotMode: ScreenshotMode, onDone: (() -> Void)? = nil) {
        switch action {
        case .screenshot:
            takeScreenshot(mode: screenshotMode)
            onDone?()
        case .mute:
            AudioController.shared.toggleMute()
            onDone?()
        case .dnd:
            toggleDoNotDisturb { _ in onDone?() }
        case .lock:
            NativeBridge.lockScreenImmediate()
        case .darkMode:
            toggleDarkMode(onDone: onDone)
        case .sleepDisplay:
            queue.async {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
                p.arguments = ["displaysleepnow"]
                try? p.run()
            }
        }
    }

    static func takeScreenshot(mode: ScreenshotMode) {
        queue.async {
            let proc = Process()
            switch mode {
            case .clipboard:
                proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                proc.arguments = ["-i", "-c"]
            case .desktop:
                let fmt = DateFormatter()
                fmt.dateFormat = "yyyy-MM-dd_HH.mm.ss"
                let desktop = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Desktop/Screenshot_\(fmt.string(from: Date())).png")
                proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                proc.arguments = ["-i", desktop.path]
            case .systemUI:
                proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
                proc.arguments = ["-a", "Screenshot"]
            }
            try? proc.run()
        }
    }

    static func toggleDarkMode(onDone: (() -> Void)?) {
        queue.async {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", "tell application \"System Events\" to tell appearance preferences to set dark mode to not dark mode"]
            try? p.run()
            p.waitUntilExit()
            DispatchQueue.main.async { onDone?() }
        }
    }

    static func isDoNotDisturbActive() -> Bool {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/DoNotDisturb/DB/Assertions.json")
        if let data = try? Data(contentsOf: url),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let arr = json["data"] as? [[String: Any]],
           let first = arr.first,
           let records = first["storeAssertionRecords"] as? [Any] {
            return !records.isEmpty
        }
        return localDNDState
    }

    static func toggleDoNotDisturb(completion: @escaping (Bool) -> Void) {
        queue.async {
            let shortcuts = listShortcuts()
            let preferred = ["切换勿扰", "勿扰开关", "勿扰模式", "Toggle DND", "Toggle Focus"]
            if let match = preferred.first(where: { shortcuts.contains($0) }) {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
                p.arguments = ["run", match]
                try? p.run()
                p.waitUntilExit()
                localDNDState.toggle()
                let active = isDoNotDisturbActive()
                DispatchQueue.main.async { completion(active) }
                return
            }
            if let url = URL(string: "x-apple.systempreferences:com.apple.Focus-Settings.extension") {
                DispatchQueue.main.async {
                    NSWorkspace.shared.open(url)
                    completion(isDoNotDisturbActive())
                }
            }
        }
    }

    private static func listShortcuts() -> Set<String> {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        p.arguments = ["list"]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = Pipe()
        guard (try? p.run()) != nil else { return [] }
        p.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let text = String(data: data, encoding: .utf8) ?? ""
        return Set(text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }
}
