import AppKit

/// Built-in display brightness through the private DisplayServices framework.
enum ScreenBrightness {
    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)

    private static var display: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 8)
        var n: UInt32 = 0
        CGGetOnlineDisplayList(8, &ids, &n)
        return ids.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }

    static func get() -> Float? {
        guard let f = dlsym(lib, "DisplayServicesGetBrightness") else { return nil }
        var v: Float = 0
        return unsafeBitCast(f, to: Get.self)(display, &v) == 0 ? v : nil
    }

    @discardableResult
    static func set(_ v: Float) -> Bool {
        guard let f = dlsym(lib, "DisplayServicesSetBrightness") else { return false }
        return unsafeBitCast(f, to: Set.self)(display, min(1, max(0, v))) == 0
    }
}

/// Keyboard backlight through the private CoreBrightness framework.
enum KeyboardLight {
    private static let client: NSObject? = {
        _ = Bundle(path: "/System/Library/PrivateFrameworks/CoreBrightness.framework")?.load()
        return (NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type)?.init()
    }()

    private static func method<T>(_ name: String, as type: T.Type) -> (NSObject, Selector, T)? {
        let selector = NSSelectorFromString(name)
        guard let c = client, c.responds(to: selector) else { return nil }
        return (c, selector, unsafeBitCast(c.method(for: selector), to: T.self))
    }

    private static var keyboard: UInt64? {
        let selector = NSSelectorFromString("copyKeyboardBacklightIDs")
        guard let c = client, c.responds(to: selector),
              let ids = c.perform(selector)?.takeRetainedValue() as? [NSNumber] else { return nil }
        return ids.first?.uint64Value
    }

    static func get() -> Float? {
        typealias F = @convention(c) (NSObject, Selector, UInt64) -> Float
        guard let id = keyboard, let (c, s, f) = method("brightnessForKeyboard:", as: F.self) else { return nil }
        return f(c, s, id)
    }

    @discardableResult
    static func set(_ v: Float) -> Bool {
        typealias F = @convention(c) (NSObject, Selector, Float, UInt64) -> Bool
        guard let id = keyboard, let (c, s, f) = method("setBrightness:forKeyboard:", as: F.self) else { return false }
        return f(c, s, min(1, max(0, v)), id)
    }
}
