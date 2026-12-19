import Foundation

/// Drives the trackpad's haptic motor through the private MultitouchSupport framework.
/// The public NSHapticFeedbackManager is meant for the app in front; this app never is.
enum Actuator {
    private typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
    private typealias DeviceID = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<UInt64>) -> Int32
    private typealias Create = @convention(c) (UInt64) -> Unmanaged<CFTypeRef>?
    private typealias Open = @convention(c) (CFTypeRef) -> Int32
    private typealias Actuate = @convention(c) (CFTypeRef, Int32, UInt32, Float, Float) -> Int32

    private static let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
    private static func symbol<T>(_ name: String, _ type: T.Type) -> T? {
        dlsym(lib, name).map { unsafeBitCast($0, to: T.self) }
    }

    private static var actuators = find()

    static func reconnect() { actuators = find() }

    private static func find() -> [CFTypeRef] {
        guard let list = symbol("MTDeviceCreateList", CreateList.self),
              let deviceID = symbol("MTDeviceGetDeviceID", DeviceID.self),
              let create = symbol("MTActuatorCreateFromDeviceID", Create.self),
              let open = symbol("MTActuatorOpen", Open.self),
              let devices = list()?.takeRetainedValue() else { return [] }
        return (0..<CFArrayGetCount(devices)).compactMap { i in
            guard let raw = CFArrayGetValueAtIndex(devices, i) else { return nil }
            var id: UInt64 = 0
            guard deviceID(UnsafeMutableRawPointer(mutating: raw), &id) == 0,
                  let actuator = create(id)?.takeRetainedValue(), open(actuator) == 0 else { return nil }
            return actuator
        }
    }

    static var available: Bool { !actuators.isEmpty }

    enum Pulse: Int32 { case soft = 3, medium = 4, hard = 6 }

    @discardableResult
    static func play(_ pulse: Pulse) -> Bool {
        guard let actuate = symbol("MTActuatorActuate", Actuate.self) else { return false }
        return actuators.map { actuate($0, pulse.rawValue, 0, 0, 0) == 0 }.contains(true)
    }
}
