import AppKit
import Foundation

struct NowPlayingState: Equatable {
    let title: String
    let artist: String
    let isPlaying: Bool
    let appBundleID: String?

    var displayText: String {
        if title.isEmpty { return "未在播放" }
        if artist.isEmpty { return title }
        return "\(title) · \(artist)"
    }

    static let empty = NowPlayingState(title: "", artist: "", isPlaying: false, appBundleID: nil)
}

final class MediaController {
    static let shared = MediaController()

    private typealias GetInfoFn = @convention(c) (DispatchQueue, @escaping @convention(block) (NSDictionary?) -> Void) -> Void
    private typealias GetPlayingFn = @convention(c) (DispatchQueue, @escaping @convention(block) (Bool) -> Void) -> Void
    private typealias SendCommandFn = @convention(c) (UInt32, NSDictionary?) -> Bool

    private let mediaRemoteHandle = dlopen(
        "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote",
        RTLD_LAZY
    )
    private let workQueue = DispatchQueue(label: "com.serein.touchbarstudio.media", qos: .utility)
    private var lastKnownBundleID: String?

    private init() {}

    func togglePlayPause() {
        if !sendMRCommand(2) { postMediaKey(16) }
    }

    func nextTrack() {
        if !sendMRCommand(4) { postMediaKey(17) }
    }

    func previousTrack() {
        if !sendMRCommand(5) { postMediaKey(18) }
    }

    func activatePlayingApp() {
        if let bid = lastKnownBundleID,
           let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == bid }) {
            app.activate(options: [])
            return
        }
        togglePlayPause()
    }

    private func sendMRCommand(_ command: UInt32) -> Bool {
        guard let h = mediaRemoteHandle,
              let sym = dlsym(h, "MRMediaRemoteSendCommand") else { return false }
        return unsafeBitCast(sym, to: SendCommandFn.self)(command, nil)
    }

    private func postMediaKey(_ keyType: Int32) {
        func send(down: Bool) {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xa00 : 0xb00)
            let data1 = Int((keyType << 16) | (down ? 0xa00 : 0xb00))
            guard let ev = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            ) else { return }
            ev.cgEvent?.post(tap: .cghidEventTap)
        }
        send(down: true)
        send(down: false)
    }

    func fetchNowPlaying(completion: @escaping (NowPlayingState) -> Void) {
        workQueue.async { [weak self] in
            guard let self else { return }
            if let mrState = self.queryMediaRemote(), !mrState.title.isEmpty {
                self.lastKnownBundleID = mrState.appBundleID
                DispatchQueue.main.async { completion(mrState) }
                return
            }
            if let fallback = self.queryRunningPlayers() {
                self.lastKnownBundleID = fallback.appBundleID
                DispatchQueue.main.async { completion(fallback) }
                return
            }
            DispatchQueue.main.async { completion(.empty) }
        }
    }

    private func queryMediaRemote() -> NowPlayingState? {
        guard let h = mediaRemoteHandle,
              let infoSym = dlsym(h, "MRMediaRemoteGetNowPlayingInfo"),
              let playingSym = dlsym(h, "MRMediaRemoteGetNowPlayingApplicationIsPlaying") else {
            return nil
        }

        let getInfo = unsafeBitCast(infoSym, to: GetInfoFn.self)
        let getPlaying = unsafeBitCast(playingSym, to: GetPlayingFn.self)

        let group = DispatchGroup()
        var infoDict: NSDictionary?
        var isPlaying = false

        group.enter()
        getInfo(workQueue) { dict in
            infoDict = dict
            group.leave()
        }
        group.enter()
        getPlaying(workQueue) { playing in
            isPlaying = playing
            group.leave()
        }

        guard group.wait(timeout: .now() + 0.4) == .success,
              let dict = infoDict,
              dict.count > 0 else { return nil }

        let title = (dict["kMRMediaRemoteNowPlayingInfoTitle"] as? String) ?? ""
        let artist = (dict["kMRMediaRemoteNowPlayingInfoArtist"] as? String) ?? ""
        let rate = (dict["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? Double) ?? 0
        guard !title.isEmpty else { return nil }
        return NowPlayingState(title: title, artist: artist, isPlaying: isPlaying || rate > 0, appBundleID: nil)
    }

    private func queryRunningPlayers() -> NowPlayingState? {
        let running = NSWorkspace.shared.runningApplications
        let runningIDs = Set(running.compactMap(\.bundleIdentifier))

        if runningIDs.contains("com.apple.Music"),
           let state = queryAppleScriptPlayer(appName: "Music", bundleID: "com.apple.Music") {
            return state
        }
        if runningIDs.contains("com.spotify.client"),
           let state = queryAppleScriptPlayer(appName: "Spotify", bundleID: "com.spotify.client") {
            return state
        }

        let windowPlayers: [(bundleID: String, ignoreTitles: Set<String>)] = [
            ("com.netease.163music", ["网易云音乐", "NeteaseMusic", ""]),
            ("com.tencent.QQMusicMac", ["QQ音乐", "QQMusic", ""]),
            ("com.soda.music", ["汽水音乐", ""]),
            ("com.bytedance.music", ["汽水音乐", ""]),
            ("com.github.qier222.YesPlayMusic", ["YesPlayMusic", ""]),
            ("cn.toside.music.desktop", ["LX Music", "洛雪音乐助手", ""]),
        ]
        for player in windowPlayers where runningIDs.contains(player.bundleID) {
            if let app = running.first(where: { $0.bundleIdentifier == player.bundleID }),
               let title = firstUsefulWindowTitle(pid: app.processIdentifier, ignore: player.ignoreTitles) {
                return NowPlayingState(title: title, artist: "", isPlaying: true, appBundleID: player.bundleID)
            }
        }
        return nil
    }

    private func queryAppleScriptPlayer(appName: String, bundleID: String) -> NowPlayingState? {
        let script = """
        tell application "\(appName)"
            if player state is stopped then return ""
            set st to (player state as string)
            set tr to name of current track
            set ar to artist of current track
            return st & "|||" & tr & "|||" & ar
        end tell
        """
        guard let output = runProcess("/usr/bin/osascript", args: ["-e", script], timeout: 0.7),
              !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "|||")
        guard parts.count >= 2 else { return nil }
        let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = parts.count > 2 ? parts[2].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        guard !title.isEmpty else { return nil }
        return NowPlayingState(
            title: title,
            artist: artist,
            isPlaying: parts[0].lowercased().contains("playing"),
            appBundleID: bundleID
        )
    }

    private func firstUsefulWindowTitle(pid: pid_t, ignore: Set<String>) -> String? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        for win in list {
            guard let ownerPID = win[kCGWindowOwnerPID as String] as? pid_t,
                  ownerPID == pid,
                  let name = win[kCGWindowName as String] as? String else { continue }
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !ignore.contains(trimmed) { return trimmed }
        }
        return nil
    }

    private func runProcess(_ path: String, args: [String], timeout: TimeInterval) -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: path)
        proc.arguments = args
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return nil }

        let deadline = Date().addingTimeInterval(timeout)
        while proc.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.02)
        }
        if proc.isRunning {
            proc.terminate()
            return nil
        }
        guard proc.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
