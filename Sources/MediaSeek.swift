import Foundation

/// The item macOS shows as "now playing", whichever app it is in.
struct NowPlaying {
    let position: Double, duration: Double, rate: Double
    let read = Date()

    var livePosition: Double { position + Date().timeIntervalSince(read) * rate }

    // macOS only lets Apple's own programs read this, so it is asked through osascript.
    private static let script = """
    $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework/').load;
    const item = $.NSClassFromString('MRNowPlayingRequest').localNowPlayingItem;
    if (item.isNil()) { '' } else {
      const info = item.nowPlayingInfo;
      const v = k => info.valueForKey('kMRMediaRemoteNowPlayingInfo' + k);
      const n = k => v(k).isNil() ? 0 : +ObjC.unwrap(v(k).description);
      const age = v('Timestamp').isNil() ? 0 : -v('Timestamp').timeIntervalSinceNow;
      [n('ElapsedTime') + age * n('PlaybackRate'), n('Duration'), n('PlaybackRate')].join(' ')
    }
    """

    /// Blocks for a moment, so call it off the main thread.
    static func fetch() -> NowPlaying? {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-l", "JavaScript", "-e", script]
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let parts = text.split(whereSeparator: \.isWhitespace).compactMap { Double($0) }
        guard parts.count == 3, parts[1] > 0 else { return nil }
        return NowPlaying(position: parts[0], duration: parts[1], rate: parts[2])
    }

    static func seek(to seconds: Double) {
        typealias SetTime = @convention(c) (Double) -> Void
        let lib = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW)
        guard let f = dlsym(lib, "MRMediaRemoteSetElapsedTime") else { return }
        unsafeBitCast(f, to: SetTime.self)(seconds)
    }
}

/// One slide along a seek edge.
final class SeekSlide {
    private var item: NowPlaying?
    private var start = 0.0, travel = 0.0, sent = Date.distantPast, ended = false
    private let update: (String?, Double, Double, Double) -> Void   // (problem, target, offset, length)

    init(update: @escaping (_ problem: String?, _ target: Double, _ offset: Double, _ length: Double) -> Void) {
        self.update = update
        DispatchQueue.global(qos: .userInteractive).async {
            let found = NowPlaying.fetch()
            DispatchQueue.main.async { [self] in
                guard let found else { update("Nothing to seek", 0, 0, 0); return }
                item = found
                start = found.livePosition
                apply()
            }
        }
    }

    func move(_ delta: Double) { travel += delta; apply() }
    func end() { ended = true; apply() }

    private func apply() {
        guard let item, travel != 0 else { return }
        let offset = seekOffset(travel: travel, duration: item.duration)
        let target = min(max(start + offset, 0), item.duration - 1)
        update(nil, target, target - start, item.duration)
        // Players stutter if every touch frame seeks, so limit the rate.
        if ended || Date().timeIntervalSince(sent) > 0.15 {
            sent = Date()
            NowPlaying.seek(to: target)
        }
    }
}
