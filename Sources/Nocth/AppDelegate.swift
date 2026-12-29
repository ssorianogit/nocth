import AppKit
import SwiftUI

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let pet = Pet()
    private var panel: PetPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = PetPanel(
            contentRect: NSRect(origin: .zero, size: Pet.windowSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let view = PetHostingView(rootView: PetView(pet: pet))
        view.pet = pet
        view.registerForDraggedTypes([.fileURL])
        panel.contentView = view

        pet.attach(to: panel)
        panel.orderFrontRegardless()
        self.panel = panel

        if CommandLine.arguments.contains("--selftest-load") {
            Task {
                var seen: [String] = []
                for _ in 0..<36 {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if let text = pet.bubble, !seen.contains(text) { seen.append(text) }
                }
                print("mood under load: \(pet.mood); bubbles seen: \(seen)")
                NSApp.terminate(nil)
            }
        }

        if CommandLine.arguments.contains("--selftest") {
            Task {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                await runSelfTest()
            }
        }
    }

    /// Sends synthetic mouse events through the panel and exercises the features end to end.
    private func runSelfTest() async {
        guard let panel else { return }
        let s = Pet.scale

        func wait(_ seconds: Double) async {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        }

        func click(_ x: CGFloat, _ y: CGFloat, count: Int = 1) {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = NSEvent.mouseEvent(
                    with: type,
                    location: NSPoint(x: x, y: y),
                    modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: panel.windowNumber,
                    context: nil,
                    eventNumber: 0,
                    clickCount: count,
                    pressure: type == .leftMouseDown ? 1 : 0
                )
                if let event { panel.sendEvent(event) }
            }
        }

        func clickChip(_ title: String) async {
            guard let chip = pet.menu?.rows.flatMap({ $0 }).first(where: { $0.title == title }),
                  let frame = pet.chipFrames[chip.id] else {
                print("chip not found: \(title)")
                return
            }
            click(frame.midX * s, (Pet.logicalSize.height - frame.midY) * s)
            await wait(0.3)
        }

        let body = (x: 120 * s, y: 100 * s)
        click(body.x, body.y)
        click(body.x, body.y, count: 2)
        print("double click opens menu: \(pet.menu != nil)")
        await wait(0.4)

        await clickChip("Dress up")
        await wait(0.4)
        print("dress page: \(pet.menu?.prompt ?? "none")")
        await clickChip("Hat >")
        await clickChip("Costume >")
        print("after Hat > and Costume >: \(pet.menu?.prompt ?? "none")")
        await clickChip("Back")
        print("back at root: \(pet.menu?.prompt ?? "none")")

        click(body.x, body.y)
        print("click on robot closes menu: \(pet.menu == nil)")

        pet.startTimer(seconds: 1, label: "test")
        await wait(1.8)
        print("timer fired, bubble: \(pet.bubble ?? "none")")

        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--selftest"), args.indices.contains(i + 1), !args[i + 1].hasPrefix("--") {
            let fixture = URL(fileURLWithPath: args[i + 1])
            pet.handleDrop([fixture])
            await wait(0.4)
            let titles = pet.menu?.rows.flatMap { $0 }.map(\.title) ?? []
            print("drop menu: \(pet.menu?.prompt ?? "none") chips: \(titles)")
            await clickChip("Zip")
            await wait(2)
            let zip = fixture.deletingPathExtension().appendingPathExtension("zip")
            print("zip created after clicking Zip: \(FileManager.default.fileExists(atPath: zip.path)), bubble: \(pet.bubble ?? "none")")
        }

        print("perch started: \(pet.startPerch())")
        await wait(1.6)
        print("perched on a window: \(pet.isPerched)")

        await wait(2.5)
        let player = Process()
        player.executableURL = URL(fileURLWithPath: "/bin/sh")
        player.arguments = ["-c", "afplay /System/Library/Sounds/Submarine.aiff"]
        try? player.run()
        await wait(4)
        print("mood while audio plays: \(pet.mood)")
        NSApp.terminate(nil)
    }
}
