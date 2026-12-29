import AppKit

/// Screenshots through the system `screencapture` tool, saved where the system saves them.
enum Screenshot {
    enum Mode {
        case area, window, screen
    }

    enum Result {
        case saved(URL)
        case copied
        case cancelled
    }

    /// Same folder the system shortcut uses (`defaults read com.apple.screencapture location`), else the Desktop.
    static func folder() -> URL {
        if let path = CFPreferencesCopyAppValue("location" as CFString, "com.apple.screencapture" as CFString) as? String {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath, isDirectory: true)
        }
        return FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
    }

    private static func nextFile() -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let base = "Screenshot \(formatter.string(from: Date()))"
        var url = folder().appendingPathComponent(base + ".png")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder().appendingPathComponent("\(base) \(n).png")
            n += 1
        }
        return url
    }

    @MainActor
    static func capture(_ mode: Mode, toClipboard: Bool) async -> Result {
        var options: [String]
        switch mode {
        case .area: options = ["-i", "-s"]
        case .window: options = ["-i", "-w"]
        case .screen: options = ["-m"]
        }
        let output = nextFile()
        let pasteboard = NSPasteboard.general
        let before = pasteboard.changeCount
        options.append(toClipboard ? "-c" : output.path)
        let arguments = options

        await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = arguments
            try? process.run()
            process.waitUntilExit()
        }.value

        if toClipboard { return pasteboard.changeCount != before ? .copied : .cancelled }
        return FileManager.default.fileExists(atPath: output.path) ? .saved(output) : .cancelled
    }
}
