import Foundation

/// Reads raw finger positions from Apple's private MultitouchSupport framework.
/// Private API: a macOS update can change it.
private typealias Device = UnsafeMutableRawPointer
private typealias Callback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
private typealias Register = @convention(c) (UnsafeMutableRawPointer, Callback) -> Void
private typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Void

// Layout of one contact record.
private let stride = 96, idOffset = 16, stateOffset = 20, xOffset = 32, yOffset = 36
private let touching: Int32 = 4

private typealias Stop = @convention(c) (UnsafeMutableRawPointer) -> Int32

private var handler: (([Touch], Double) -> Void)?

private let onFrame: Callback = { _, data, count, time, _ in
    var touches: [Touch] = []
    if let data {
        for i in 0..<Int(count) {
            let p = data + i * stride
            guard p.load(fromByteOffset: stateOffset, as: Int32.self) == touching else { continue }
            touches.append(Touch(id: p.load(fromByteOffset: idOffset, as: Int32.self),
                                 x: p.load(fromByteOffset: xOffset, as: Float.self),
                                 y: p.load(fromByteOffset: yOffset, as: Float.self)))
        }
    }
    DispatchQueue.main.async { handler?(touches, time) }
    return 0
}

enum Multitouch {
    private static var devices: CFArray?    // kept alive while running

    private static let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)

    /// Returns the number of trackpads being read.
    static func start(_ onTouches: @escaping ([Touch], Double) -> Void) -> Int {
        handler = onTouches
        return connect()
    }

    /// Drops the old connection and makes a new one. It can go dead while the Mac sleeps.
    static func reconnect() -> Int {
        if let devices, let stop = dlsym(lib, "MTDeviceStop") {
            for i in 0..<CFArrayGetCount(devices) {
                guard let raw = CFArrayGetValueAtIndex(devices, i) else { continue }
                _ = unsafeBitCast(stop, to: Stop.self)(UnsafeMutableRawPointer(mutating: raw))
            }
        }
        return connect()
    }

    private static func connect() -> Int {
        guard let list = dlsym(lib, "MTDeviceCreateList"),
              let register = dlsym(lib, "MTRegisterContactFrameCallback"),
              let start = dlsym(lib, "MTDeviceStart"),
              let found = unsafeBitCast(list, to: CreateList.self)()?.takeRetainedValue()
        else { return 0 }
        devices = found
        let count = CFArrayGetCount(found)
        for i in 0..<count {
            guard let raw = CFArrayGetValueAtIndex(found, i) else { continue }
            let device = UnsafeMutableRawPointer(mutating: raw)
            unsafeBitCast(register, to: Register.self)(device, onFrame)
            unsafeBitCast(start, to: Start.self)(device, 0)
        }
        return count
    }
}
