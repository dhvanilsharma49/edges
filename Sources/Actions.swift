import AppKit

/// What a slide controls.
enum Slider: String, CaseIterable {
    case volume, brightness, keyboard, none
    var title: String {
        ["volume": "Volume", "brightness": "Screen brightness", "keyboard": "Keyboard backlight", "none": "Nothing"][rawValue]!
    }
    func get() -> Float? {
        switch self {
        case .volume: return Volume.get()
        case .brightness: return ScreenBrightness.get()
        case .keyboard: return KeyboardLight.get()
        case .none: return nil
        }
    }
    func set(_ v: Float) {
        switch self {
        case .volume: Volume.set(v)
        case .brightness: ScreenBrightness.set(v)
        case .keyboard: KeyboardLight.set(v)
        case .none: break
        }
    }
}

/// What a swipe or double-tap does. Stored as "kind" or "kind:argument".
enum Action {
    static let simple: [(id: String, title: String)] = [
        ("none", "Nothing"), ("mute", "Mute"), ("play", "Play / pause"),
        ("next", "Next track"), ("previous", "Previous track"),
    ]

    static func title(_ id: String) -> String {
        if id.hasPrefix("app:") { return "Open " + URL(fileURLWithPath: String(id.dropFirst(4))).deletingPathExtension().lastPathComponent }
        if id.hasPrefix("shortcut:") { return "Shortcut: " + id.dropFirst(9) }
        return simple.first { $0.id == id }?.title ?? id
    }

    /// Media keys are posted as events, which needs Accessibility permission.
    static func needsAccess(_ id: String) -> Bool { ["play", "next", "previous"].contains(id) }

    static func run(_ id: String) {
        switch id {
        case "mute": _ = Volume.toggleMute()
        case "play": mediaKey(16)
        case "next": mediaKey(17)
        case "previous": mediaKey(18)
        default:
            if id.hasPrefix("app:") {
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
        "tap.topLeft": "mute", "tap.topRight": "play", "tap.bottomLeft": "none", "tap.bottomRight": "none",
    ]
    static func get(_ key: String) -> String { store.string(forKey: key) ?? defaults[key] ?? "none" }
    static func set(_ key: String, _ value: String) { store.set(value, forKey: key) }
    static func slider(_ edge: SlideEdge) -> Slider { Slider(rawValue: get("slide." + edge.rawValue)) ?? .none }
    static var haptics: Haptics {
        get { Haptics(rawValue: store.string(forKey: "haptics") ?? "") ?? .light }
        set { store.set(newValue.rawValue, forKey: "haptics") }
    }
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
