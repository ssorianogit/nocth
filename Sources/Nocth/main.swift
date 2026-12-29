import AppKit

let args = CommandLine.arguments

// Headless hooks used to verify rendering and compression without the GUI.
if let i = args.firstIndex(of: "--snapshot"), args.indices.contains(i + 1) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { Snapshot.write(to: args[i + 1]) }
    exit(0)
}

if args.contains("--probe") {
    _ = NSApplication.shared
    print("idle seconds: \(SystemProbe.idleSeconds())")
    print("audio playing: \(SystemProbe.audioIsPlaying())")
    print("battery: \(SystemProbe.battery().map { "\($0.percent)% charging=\($0.charging)" } ?? "none")")
    let first = SystemProbe.cpuTicks()
    Thread.sleep(forTimeInterval: 1)
    if let a = first, let b = SystemProbe.cpuTicks(), b.total > a.total {
        print("cpu usage over 1s: \(Int(Double(b.busy - a.busy) / Double(b.total - a.total) * 100))%")
    }
    print("free disk: \(SystemProbe.freeDiskBytes().map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "unknown")")
    print("thermal state raw: \(ProcessInfo.processInfo.thermalState.rawValue)")
    print("top process: \(SystemProbe.topProcess() ?? "none above 20%")")
    print("screen recording allowed: \(CGPreflightScreenCaptureAccess())")
    print("screenshot folder: \(Screenshot.folder().path)")
    let tops = SystemProbe.windowTops()
    print("windows with a usable top edge: \(tops.count)")
    for top in tops.prefix(5) { print("  id \(top.id) x \(Int(top.minX))...\(Int(top.maxX)) top y \(Int(top.topY))") }
    exit(0)
}

if let i = args.firstIndex(of: "--icon"), args.indices.contains(i + 1) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { Snapshot.writeIcon(to: args[i + 1]) }
    exit(0)
}

if let i = args.firstIndex(of: "--snapshot-menu"), args.indices.contains(i + 1) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { Snapshot.writeMenus(to: args[i + 1]) }
    exit(0)
}

if let i = args.firstIndex(of: "--snapshot-bender"), args.indices.contains(i + 1) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { Snapshot.writeBender(to: args[i + 1]) }
    exit(0)
}

if let i = args.firstIndex(of: "--snapshot-outfits"), args.indices.contains(i + 1) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { Snapshot.writeOutfits(to: args[i + 1]) }
    exit(0)
}

if let i = args.firstIndex(of: "--compress") {
    let paths = Array(args[(i + 1)...])
    Task {
        for path in paths {
            do {
                let out = try await Compressor.compress(URL(fileURLWithPath: path))
                print("\(out.output.path) \(out.before) -> \(out.after)")
            } catch {
                print("failed: \(path): \(error.localizedDescription)")
            }
        }
        exit(0)
    }
    RunLoop.main.run()
}

MainActor.assumeIsolated {
    if let i = args.firstIndex(of: "--weather"), args.indices.contains(i + 1) {
    Task {
        do {
            print(try await Weather.fetch(city: args[i + 1]).summary)
        } catch {
            print("failed: \(error)")
        }
        exit(0)
    }
    RunLoop.main.run()
}

let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
