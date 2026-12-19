import AppKit
import SwiftUI

/// The drop-down panel under the menu bar icon.
final class DropPanel: NSPanel {
    private var monitor: Any?
    private var timer: Timer?
    var onClose: () -> Void = {}

    static func background(_ content: PanelView) -> some View {
        content
            .background(WaveBackground().opacity(0.9))     // the rest lets the desktop through
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.18)))
    }

    init(model: Model) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        appearance = NSAppearance(named: .darkAqua)
        let host = FirstClickHost(rootView: AnyView(Self.background(PanelView(model: model))))
        let size = host.fittingSize
        let glass = NSGlassEffectView(frame: NSRect(origin: .zero, size: size))
        glass.cornerRadius = 28
        glass.contentView = host
        contentView = glass
        setContentSize(size)
    }

    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { dismiss() }

    func show(under button: NSStatusBarButton, refresh: @escaping () -> Void) {
        guard let window = button.window, let screen = window.screen else { return }
        refresh()
        let anchor = window.frame
        let x = min(max(anchor.midX - frame.width / 2, screen.visibleFrame.minX + 8),
                    screen.visibleFrame.maxX - frame.width - 8)
        setFrameOrigin(NSPoint(x: x, y: anchor.minY - frame.height - 6))
        makeKeyAndOrderFront(nil)
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.dismiss()
        }
        // Picks up volume or brightness changed elsewhere while the panel is open.
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in refresh() }
    }

    func dismiss() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        timer?.invalidate()
        orderOut(nil)
        onClose()
    }
}

private final class FirstClickHost: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
