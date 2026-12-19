import AppKit

/// What a slide controls. The first three set a level; the rest repeat a step as the finger moves.
enum Slider: String, CaseIterable {
    case volume, brightness, keyboard, seek, scroll, zoom, tabs, none
    var title: String {
        ["volume": "Volume", "brightness": "Screen brightness", "keyboard": "Keyboard backlight",
         "seek": "Seek (arrow keys)", "scroll": "Fast scroll", "zoom": "Zoom", "tabs": "Switch tabs",
         "none": "Nothing"][rawValue]!
    }
    var isStepped: Bool { [.seek, .scroll, .zoom, .tabs].contains(self) }
    func get() -> Float? {
        switch self {
        case .volume: return Volume.get()
        case .brightness: return ScreenBrightness.get()
        case .keyboard: return KeyboardLight.get()
        default: return nil
        }
    }
    func set(_ v: Float) {
        switch self {
        case .volume: Volume.set(v)
        case .brightness: ScreenBrightness.set(v)
        case .keyboard: KeyboardLight.set(v)
        default: break
        }
    }
    /// One step of a stepped slider. `forward` is up or right.
    func step(forward: Bool, vertical: Bool) {
        switch self {
        case .seek: Keys.press(forward ? 124 : 123)
        case .scroll: Keys.scroll(vertical: vertical, forward: forward)
        case .zoom: Keys.press(forward ? 24 : 27, .maskCommand)
        case .tabs: Keys.press(48, forward ? .maskControl : [.maskControl, .maskShift])
        default: break
        }
    }
}

/// Synthetic keys and scrolling. Needs Accessibility permission.
enum Keys {
    static func press(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
            event?.flags = flags
            event?.post(tap: .cghidEventTap)
        }
    }
    static func scroll(vertical: Bool, forward: Bool) {
        let amount: Int32 = forward ? 4 : -4
        CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2,
                wheel1: vertical ? amount : 0, wheel2: vertical ? 0 : -amount, wheel3: 0)?.post(tap: .cghidEventTap)
    }
}

/// What a swipe or double-tap does. Stored as "kind" or "kind:argument".
enum Action {
    static let simple: [(id: String, title: String)] = [
        ("none", "Nothing"), ("mute", "Mute"), ("play", "Play / pause"),
        ("next", "Next track"), ("previous", "Previous track"), ("mic", "Mute microphone"),
        ("mission", "Mission Control"), ("screenshot", "Screenshot a selection"), ("spotlight", "Spotlight"),
        ("copy", "Copy"), ("paste", "Paste"), ("undo", "Undo"),
        ("newtab", "New tab"), ("closetab", "Close tab"), ("reopentab", "Reopen closed tab"),
        ("fullscreen", "Full screen"), ("hide", "Hide app"),
        ("displaysleep", "Turn display off"), ("lock", "Lock screen"),
    ]

    private static let shortcutsByID: [String: (CGKeyCode, CGEventFlags)] = [
        "screenshot": (21, [.maskCommand, .maskShift]), "spotlight": (49, .maskCommand),
        "copy": (8, .maskCommand), "paste": (9, .maskCommand), "undo": (6, .maskCommand),
        "newtab": (17, .maskCommand), "closetab": (13, .maskCommand), "reopentab": (17, [.maskCommand, .maskShift]),
        "fullscreen": (3, [.maskCommand, .maskControl]), "hide": (4, .maskCommand), "lock": (12, [.maskCommand, .maskControl]),
    ]

    static func title(_ id: String) -> String {
        if id.hasPrefix("app:") { return "Open " + URL(fileURLWithPath: String(id.dropFirst(4))).deletingPathExtension().lastPathComponent }
        if id.hasPrefix("shortcut:") { return "Shortcut: " + id.dropFirst(9) }
        return simple.first { $0.id == id }?.title ?? id
    }

    /// Media keys are posted as events, which needs Accessibility permission.
    static func needsAccess(_ id: String) -> Bool { ["play", "next", "previous"].contains(id) || shortcutsByID[id] != nil }

    static func run(_ id: String) {
        switch id {
        case "mute": _ = Volume.toggleMute()
        case "play": mediaKey(16)
        case "next": mediaKey(17)
        case "previous": mediaKey(18)
        case "mic": _ = Volume.toggleMicMute()
        case "mission": NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Mission Control.app"))
        case "displaysleep": _ = try? Process.run(URL(fileURLWithPath: "/usr/bin/pmset"), arguments: ["displaysleepnow"])
        default:
            if let (code, flags) = shortcutsByID[id] {
                Keys.press(code, flags)
            } else if id.hasPrefix("app:") {
                NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: String(id.dropFirst(4))),
                                                   configuration: NSWorkspace.OpenConfiguration())
            } else if id.hasPrefix("shortcut:") {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
                p.arguments = ["run", String(id.dropFirst(9))]
                try? p.run()
            }
        }
    }

    private static func mediaKey(_ key: Int) {
        for down in [true, false] {
            let flags = down ? 0xA00 : 0xB00
            NSEvent.otherEvent(with: .systemDefined, location: .zero,
                modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flags)), timestamp: 0, windowNumber: 0,
                context: nil, subtype: 8, data1: (key << 16) | flags, data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }
}

/// Saved choices.
enum Settings {
    private static let store = UserDefaults.standard
    private static let defaults = [
        "slide.left": "brightness", "slide.right": "volume", "slide.top": "keyboard",
        "swipe.left": "previous", "swipe.right": "next",
        "tap.topLeft": "mute", "tap.topRight": "play", "tap.bottomLeft": "none", "tap.bottomRight": "none", "tap.bottomMiddle": "play",
    ]
    static func get(_ key: String) -> String { store.string(forKey: key) ?? defaults[key] ?? "none" }
    static func set(_ key: String, _ value: String) { store.set(value, forKey: key) }
    static func slider(_ edge: SlideEdge) -> Slider { Slider(rawValue: get("slide." + edge.rawValue)) ?? .none }
    static var hapticStrength: Double {     // 0...1
        get {
            store.object(forKey: "hapticStrength") as? Double
                ?? Double(store.object(forKey: "hapticLevel") as? Int ?? 2) / 4
        }
        set { store.set(newValue, forKey: "hapticStrength") }
    }
    /// The pulse that strength falls on.
    static var haptics: Haptics { Haptics(rawValue: Int((hapticStrength * 4).rounded(.up))) ?? .medium }
    static var sensitivity: Double {        // 1 = a full-height slide covers a bit more than the whole range
        get { store.object(forKey: "sensitivity") as? Double ?? 1 }
        set { store.set(newValue, forKey: "sensitivity") }
    }
    static var edgeWidth: Double {          // fraction of the trackpad
        get { store.object(forKey: "edgeWidth") as? Double ?? 0.07 }
        set { store.set(newValue, forKey: "edgeWidth") }
    }
    static var requireOption: Bool {
        get { store.bool(forKey: "requireOption") }
        set { store.set(newValue, forKey: "requireOption") }
    }
}
