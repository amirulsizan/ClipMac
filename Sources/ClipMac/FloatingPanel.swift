import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {
    var onKeyEvent: ((NSEvent) -> Bool)?
    var onEscape: (() -> Void)?

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        animationBehavior = .utilityWindow
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }

    override func keyDown(with event: NSEvent) {
        if let onKeyEvent, onKeyEvent(event) {
            return
        }
        super.keyDown(with: event)
    }

    func positionNearCursor(size: NSSize) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens.first

        var origin = NSPoint(
            x: mouseLocation.x - size.width * 0.25,
            y: mouseLocation.y - size.height - 12
        )

        if let visible = screen?.visibleFrame {
            let padding: CGFloat = 12
            if origin.x + size.width > visible.maxX - padding {
                origin.x = visible.maxX - size.width - padding
            }
            if origin.x < visible.minX + padding {
                origin.x = visible.minX + padding
            }
            if origin.y < visible.minY + padding {
                // Place above cursor if near bottom edge
                let aboveY = mouseLocation.y + 16
                origin.y = min(aboveY, visible.maxY - size.height - padding)
            }
            if origin.y + size.height > visible.maxY - padding {
                origin.y = visible.maxY - size.height - padding
            }
            if origin.y < visible.minY + padding {
                origin.y = visible.minY + padding
            }
        }

        setFrame(NSRect(origin: origin, size: size), display: true)
    }
}

struct VisualEffectBackground: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = 14
        view.layer?.masksToBounds = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
