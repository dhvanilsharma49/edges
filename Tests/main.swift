import Foundation

/// Feeds frames 0.05 s apart.
func run(_ frames: [[Touch]]) -> [EdgeRecognizer.Event] {
    var r = EdgeRecognizer()
    return frames.enumerated().flatMap { r.feed($1, at: Double($0) * 0.05) }
}
func t(_ x: Float, _ y: Float, _ id: Int32 = 1) -> Touch { Touch(id: id, x: x, y: y) }
var failed = 0
func check(_ name: String, _ ok: Bool) { print(ok ? "ok  " : "FAIL", name); if !ok { failed += 1 } }

for (edge, a, b, c) in [(SlideEdge.right, t(0.97, 0.3), t(0.97, 0.4), t(0.97, 0.5)),
                        (.left, t(0.02, 0.3), t(0.02, 0.4), t(0.02, 0.5)),
                        (.top, t(0.3, 0.97), t(0.4, 0.97), t(0.5, 0.97))] {
    let e = run([[a], [b], [c], []])
    check("\(edge) slide", e.count == 3 && e.first == .began(edge) && e.last == .ended)
}
check("slide from a corner follows direction", run([[t(0.98, 0.98)], [t(0.98, 0.85)]]) == [.began(.right)])
check("slide in the middle is ignored", run([[t(0.5, 0.2)], [t(0.5, 0.6)], []]).isEmpty)
check("drifting into the edge is ignored", run([[t(0.8, 0.2)], [t(0.97, 0.3)], [t(0.97, 0.6)], []]).isEmpty)
check("inward swipe is ignored", run([[t(0.97, 0.5)], [t(0.8, 0.51)], [t(0.8, 0.8)], []]).isEmpty)
check("two fingers are ignored", run([[t(0.97, 0.2), t(0.5, 0.2, 2)], [t(0.97, 0.6)], []]).isEmpty)
check("second finger ends a slide", run([[t(0.97, 0.2)], [t(0.97, 0.3)], [t(0.97, 0.3), t(0.5, 0.5, 2)]]) == [.began(.right), .ended])
check("bottom swipe right, once", run([[t(0.3, 0.02)], [t(0.4, 0.02)], [t(0.55, 0.02)], [t(0.8, 0.02)], []]) == [.swipe(right: true)])
check("bottom swipe left", run([[t(0.7, 0.02)], [t(0.4, 0.02)], []]) == [.swipe(right: false)])
check("short bottom move is ignored", run([[t(0.3, 0.02)], [t(0.38, 0.02)], []]).isEmpty)
let corner = t(0.03, 0.97)
var bottom = EdgeRecognizer(); bottom.bottomSlides = true
let slid = [[t(0.3, 0.02)], [t(0.4, 0.02)], [t(0.6, 0.02)], []].enumerated().flatMap { bottom.feed($1, at: Double($0) * 0.05) }
check("bottom edge as a slider", slid.first == .began(.bottom) && slid.last == .ended && slid.count == 3)
check("short seek is a few seconds", (2...4).contains(seekOffset(travel: 0.1, duration: 2912)))
check("long seek is several percent", seekOffset(travel: 0.9, duration: 2912) / 2912 > 0.08)
check("seek back mirrors forward", seekOffset(travel: -0.4, duration: 600) == -seekOffset(travel: 0.4, duration: 600))
check("corner double-tap", run([[corner], [], [corner], []]) == [.doubleTap(.topLeft)])
let middle = t(0.5, 0.02)
check("bottom middle double-tap", run([[middle], [], [middle], []]) == [.doubleTap(.bottomMiddle)])
check("bottom off-centre tap is ignored", run([[t(0.25, 0.02)], [], [t(0.25, 0.02)], []]).isEmpty)
check("single tap is ignored", run([[corner], []]).isEmpty)
check("slow second tap is ignored", run([[corner], []] + Array(repeating: [], count: 12) + [[corner], []]).isEmpty)
check("taps in different corners are ignored", run([[corner], [], [t(0.97, 0.97)], []]).isEmpty)
check("long press is not a tap", run(Array(repeating: [corner], count: 10) + [[], [corner], []]).isEmpty)
exit(failed == 0 ? 0 : 1)
