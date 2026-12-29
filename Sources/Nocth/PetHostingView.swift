import AppKit
import SwiftUI

/// Owns all input so behavior does not depend on SwiftUI gesture delivery in a non-key panel.
/// While the speech-bubble menu is open, clicks above the robot are resolved against the chip frames SwiftUI reports.
final class PetHostingView<Content: View>: NSHostingView<Content> {
    weak var pet: Pet?
    private var forwarding = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func inMenuArea(_ event: NSEvent) -> Bool {
        MainActor.assumeIsolated { (pet?.menu != nil) && event.locationInWindow.y > Pet.menuBottom * Pet.scale }
    }

    override func mouseDown(with event: NSEvent) {
        forwarding = inMenuArea(event)
        if !forwarding {
            MainActor.assumeIsolated { pet?.mouseDown() }
        }
    }

    override func mouseDragged(with event: NSEvent) {
        if !forwarding {
            MainActor.assumeIsolated { pet?.mouseDragged() }
        }
    }

    override func mouseUp(with event: NSEvent) {
        if forwarding {
            forwarding = false
            let p = convert(event.locationInWindow, from: nil)
            let top = CGPoint(x: p.x / Pet.scale, y: (isFlipped ? p.y : bounds.height - p.y) / Pet.scale)
            MainActor.assumeIsolated { pet?.menuClick(at: top) }
        } else {
            let count = event.clickCount
            MainActor.assumeIsolated { pet?.mouseUp(clickCount: count) }
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        MainActor.assumeIsolated { pet?.openMenu() }
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        MainActor.assumeIsolated { pet?.setTargeted(true) }
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        MainActor.assumeIsolated { pet?.setTargeted(false) }
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL] ?? []
        MainActor.assumeIsolated {
            pet?.setTargeted(false)
            pet?.handleDrop(urls)
        }
        return !urls.isEmpty
    }
}
