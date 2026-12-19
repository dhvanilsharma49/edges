import CoreAudio

/// Volume of the current default output device, 0...1.
enum Volume {
    fileprivate static func device() -> AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    private static var address = AudioObjectPropertyAddress(
        mSelector: AudioObjectPropertySelector(0x766D_7663),    // 'vmvc', virtual main volume
        mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)

    static func get() -> Float? {
        guard let id = device() else { return nil }
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    @discardableResult
    static func set(_ value: Float) -> Bool {
        guard let id = device() else { return false }
        var v = Float32(min(1, max(0, value)))
        return AudioObjectSetPropertyData(id, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &v) == noErr
    }
}

extension Volume {
    /// Flips mute on the default input device. Returns the new state.
    static func toggleMicMute() -> Bool? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var input = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &input, 0, nil, &size, &id) == noErr else { return nil }
        var mute = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &mute, 0, nil, &size, &value) == noErr else { return nil }
        value = value == 0 ? 1 : 0
        return AudioObjectSetPropertyData(id, &mute, 0, nil, size, &value) == noErr ? value == 1 : nil
    }

    /// Flips mute on the default output device. Returns the new state.
    static func toggleMute() -> Bool? {
        guard let id = device() else { return nil }
        var mute = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &mute, 0, nil, &size, &value) == noErr else { return nil }
        value = value == 0 ? 1 : 0
        return AudioObjectSetPropertyData(id, &mute, 0, nil, size, &value) == noErr ? value == 1 : nil
    }
}
