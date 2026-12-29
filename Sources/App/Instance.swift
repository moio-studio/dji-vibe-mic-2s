import AppKit
import Darwin

/// One session owner across release, debug and direct command-line launches.
/// The OS drops the advisory lock on exit, including crash or force quit.
final class Instance {
    private var descriptor: Int32 = -1
    private let directory: URL

    static let bundleID = "studio.moio.vibemic2s"
    /// Pause safely if upstream DJI Mic listeners are running to avoid contending over USB/HID.
    static let conflictingIDs: Set<String> = [
        "local.dji-vibe-mic",
        "local.dji-vibe-mic.power",
        "local.dji-vibe-mic.preview",
        "io.github.dji-vibe-mic.mic3",
        "io.github.dji-vibe-mic.mic3.power",
    ]
    static let conflictingNames: Set<String> = [
        "Vibe Mic 3",
        "Mic3 Power",
        "dji-vibe-mic",
    ]

    static var conflictingRunning: Bool {
        if conflictingIDs.contains(where: { id in
            NSRunningApplication.runningApplications(withBundleIdentifier: id).contains { !$0.isTerminated }
        }) {
            return true
        }
        return NSWorkspace.shared.runningApplications.contains { app in
            !app.isTerminated
                && app.bundleIdentifier != bundleID
                && app.processIdentifier != getpid()
                && conflictingNames.contains(app.localizedName ?? "")
        }
    }

    init(
        directory: URL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(Instance.bundleID)
    ) {
        self.directory = directory
    }

    func acquire() -> Bool {
        if descriptor >= 0 { return true }
        do {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
        } catch { return false }
        let path = directory.appendingPathComponent("instance").path
        let fd = Darwin.open(path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return false }
        var item = stat()
        guard fstat(fd, &item) == 0, item.st_uid == getuid(), (item.st_mode & S_IFMT) == S_IFREG,
            flock(fd, LOCK_EX | LOCK_NB) == 0
        else {
            Darwin.close(fd)
            return false
        }
        descriptor = fd
        return true
    }

    func activateOwner() {
        for id in [Self.bundleID] {
            if let owner = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: {
                $0.processIdentifier != getpid() && !$0.isTerminated
            }), let url = owner.bundleURL {
                let options = NSWorkspace.OpenConfiguration()
                options.createsNewApplicationInstance = false
                NSWorkspace.shared.openApplication(at: url, configuration: options)
                return
            }
        }
    }

    deinit { if descriptor >= 0 { Darwin.close(descriptor) } }
}
