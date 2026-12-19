import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Holds the pointer still during a slide. Needs Accessibility permission.
final class PointerFreeze {
    static var active = false
    private var tap: CFMachPort?

    func install() -> Bool {
        if tap != nil { return true }
        let mask = CGEventMask(1 << CGEventType.mouseMoved.rawValue)
        let callback: CGEventTapCallBack = { _, type, event, ref in
            if type == .tapDisabledByTimeout, let ref {
                let port = Unmanaged<PointerFreeze>.fromOpaque(ref).takeUnretainedValue().tap
                if let port { CGEvent.tapEnable(tap: port, enable: true) }
            }
            if type == .mouseMoved && PointerFreeze.active { return nil }
            return Unmanaged.passUnretained(event)
        }
        tap = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                                eventsOfInterest: mask, callback: callback,
                                userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let tap else { return false }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        return true
    }
}

final class App: NSObject, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let freeze = PointerFreeze()
    private var recognizer = EdgeRecognizer()
    private var sliding = Slider.none
    private var level: Float = 0
    private var trackpads = 0
    private var shortcuts: [String] = []
    private var hideTitle: DispatchWorkItem?
    private let model = Model()
    private var panel: DropPanel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.image = NSImage(systemSymbolName: "rectangle.righthalf.inset.filled",
                                     accessibilityDescription: "Edges")
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        model.openMenu = { [unowned self] in open($0) }
        model.refresh()
        panel = DropPanel(model: model)
        trackpads = Multitouch.start { [unowned self] in handle($0, $1) }
        NSLog("Edges: reading %d trackpad(s)", trackpads)
        _ = freeze.install()
        loadShortcuts()
    }

    // MARK: Gestures

    private func handle(_ touches: [Touch], _ time: Double) {
        recognizer.margin = Float(Settings.edgeWidth)
        for event in recognizer.feed(touches, at: time) {
            if case .ended = event { sliding = .none; PointerFreeze.active = false; continue }
            if Settings.requireOption && !NSEvent.modifierFlags.contains(.option) { continue }
            switch event {
            case .began(let edge):
                let slider = Settings.slider(edge)
                guard let value = slider.get() else { continue }
                sliding = slider
                level = value
                PointerFreeze.active = true
            case .moved(let delta):
                guard sliding != .none else { continue }
                let old = level
                level = min(1, max(0, level + delta * 1.3 * Float(Settings.sensitivity)))
                sliding.set(level)
                for edge in SlideEdge.allCases where Settings.slider(edge) == sliding { model.levels[edge] = level }
                if Int(old * 16) != Int(level * 16) { tick() }
                show("\(sliding.title) \(Int((level * 100).rounded()))%")
            case .swipe(let right):
                perform("swipe." + (right ? "right" : "left"))
            case .doubleTap(let corner):
                perform("tap." + corner.rawValue)
            case .ended:
                break
            }
        }
    }

    private func perform(_ key: String) {
        let id = Settings.get(key)
        guard id != "none" else { return }
        if Action.needsAccess(id) && !AXIsProcessTrusted() { show("Needs Accessibility"); return }
        Action.run(id)
        tick()
        show(Action.title(id))
    }

    private func tick() {
        guard Settings.haptics != .off else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(Settings.haptics == .strong ? .levelChange : .alignment,
                                                         performanceTime: .now)
    }

    private func show(_ text: String) {
        item.button?.title = " " + text
        model.message = text
        hideTitle?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.item.button?.title = ""
            self?.model.message = "Slide an edge"
        }
        hideTitle = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    // MARK: Panel and menus

    @objc private func togglePanel() {
        guard let button = item.button else { return }
        if panel.isVisible { panel.dismiss(); return }
        panel.show(under: button) { [unowned self] in
            model.ready = trackpads > 0 && freeze.install() && AXIsProcessTrusted()
            model.refresh()
        }
        loadShortcuts()
    }

    private func open(_ kind: PanelMenu) {
        let menu = NSMenu()
        switch kind {
        case .edge(let edge): addSliderChoices(menu, edge)
        case .corner(let corner): addActionChoices(menu, "tap." + corner.rawValue)
        case .corners:
            for c in Corner.allCases { addTrigger(menu, "Double-tap " + words(c), "tap." + c.rawValue) }
        case .media:
            addTrigger(menu, "Bottom swipe left", "swipe.left")
            addTrigger(menu, "Bottom swipe right", "swipe.right")
        case .settings:
            for edge in SlideEdge.allCases {
                addSliderChoices(submenu(menu, "\(edge.rawValue.capitalized) edge: \(Settings.slider(edge).title)"), edge)
            }
            menu.addItem(.separator())
            let option = menu.addItem(withTitle: "Only while holding ⌥", action: #selector(toggleOption), keyEquivalent: "")
            option.target = self
            option.state = Settings.requireOption ? .on : .off
        case .more:
            if trackpads == 0 { menu.addItem(withTitle: "No trackpad found", action: nil, keyEquivalent: "") }
            menu.addItem(withTitle: "Allow Accessibility…", action: #selector(askAccess), keyEquivalent: "").target = self
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    private func words(_ c: Corner) -> String {
        ["topLeft": "top left", "topRight": "top right", "bottomLeft": "bottom left", "bottomRight": "bottom right"][c.rawValue]!
    }

    private func addSliderChoices(_ menu: NSMenu, _ edge: SlideEdge) {
        let current = Settings.slider(edge)
        for s in Slider.allCases { choice(menu, s.title, "slide." + edge.rawValue, s.rawValue, s == current) }
    }

    private func addTrigger(_ menu: NSMenu, _ name: String, _ key: String) {
        addActionChoices(submenu(menu, "\(name): \(Action.title(Settings.get(key)))"), key)
    }

    private func addActionChoices(_ sub: NSMenu, _ key: String) {
        let current = Settings.get(key)
        for a in Action.simple { choice(sub, a.title, key, a.id, a.id == current) }
        sub.addItem(.separator())
        if current.hasPrefix("app:") { choice(sub, Action.title(current), key, current, true) }
        let pick = sub.addItem(withTitle: "Open an app…", action: #selector(pickApp(_:)), keyEquivalent: "")
        pick.target = self
        pick.representedObject = key
        let list = submenu(sub, "Run a shortcut")
        for name in shortcuts { choice(list, name, key, "shortcut:" + name, current == "shortcut:" + name) }
        if shortcuts.isEmpty { list.addItem(withTitle: "No shortcuts found", action: nil, keyEquivalent: "") }
    }

    private func submenu(_ parent: NSMenu, _ title: String) -> NSMenu {
        let entry = parent.addItem(withTitle: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        entry.submenu = sub
        return sub
    }

    private func choice(_ menu: NSMenu, _ title: String, _ key: String, _ value: String, _ on: Bool) {
        let entry = menu.addItem(withTitle: title, action: #selector(choose(_:)), keyEquivalent: "")
        entry.target = self
        entry.representedObject = [key, value]
        entry.state = on ? .on : .off
    }

    @objc private func choose(_ sender: NSMenuItem) {
        if let pair = sender.representedObject as? [String] { Settings.set(pair[0], pair[1]); model.changed() }
    }

    @objc private func pickApp(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url { Settings.set(key, "app:" + url.path); model.changed() }
    }

    @objc private func toggleOption() { Settings.requireOption.toggle() }

    @objc private func askAccess() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    private func loadShortcuts() {
        DispatchQueue.global().async { [weak self] in
            let p = Process(), pipe = Pipe()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            p.arguments = ["list"]
            p.standardOutput = pipe
            guard (try? p.run()) != nil else { return }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let names = String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init).sorted()
            DispatchQueue.main.async { self?.shortcuts = names }
        }
    }
}

let app = NSApplication.shared
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
    let model = Model()
    model.ready = true
    model.refresh()
    MainActor.assumeIsolated {
        let renderer = ImageRenderer(content: DropPanel.background(PanelView(model: model)))
        renderer.scale = 2
        if let image = renderer.cgImage, let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
        }
    }
    exit(0)
}
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
