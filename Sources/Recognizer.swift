/// One finger on the trackpad. x and y run 0...1, with (0, 0) at the bottom left.
struct Touch {
    let id: Int32
    let x: Float
    let y: Float
}

enum SlideEdge: String, CaseIterable { case left, right, top, bottom }
enum Corner: String, CaseIterable { case topLeft, topRight, bottomLeft, bottomRight, bottomMiddle }

/// Turns touch frames into edge slides, bottom swipes and double-taps (corners and bottom middle).
/// No system calls, so it can be tested.
struct EdgeRecognizer {
    var margin: Float = 0.07          // how close to an edge a gesture must begin
    var activation: Float = 0.03      // travel needed before a slide counts
    var swipeDistance: Float = 0.2    // bottom-edge travel for a swipe
    var cornerSize: Float = 0.12
    var tapTime = 0.25, doubleTapGap = 0.4

    var bottomSlides = false          // the bottom edge is a slider, not a swipe

    enum Event: Equatable {
        case began(SlideEdge)
        case moved(Float)             // travel since the last event, + is up or right
        case ended
        case swipe(right: Bool)
        case doubleTap(Corner)
    }

    private struct Start {
        let id: Int32, x: Float, y: Float, time: Double
        var moved = false
    }
    private enum State {
        case idle
        case armed(Start)
        case sliding(id: Int32, edge: SlideEdge, last: Float)
        case ignored                  // wait for all fingers to lift
    }
    private var state = State.idle
    private var lastTap: (corner: Corner, time: Double)?

    var isSliding: Bool { if case .sliding = state { return true }; return false }

    mutating func feed(_ touches: [Touch], at time: Double) -> [Event] {
        // Exactly one finger: anything else is a normal gesture or a resting palm.
        guard touches.count == 1, let t = touches.first else {
            var events: [Event] = isSliding ? [.ended] : []
            if touches.isEmpty {
                if case let .armed(s) = state { events += tap(s, at: time) }
                state = .idle
            } else {
                state = .ignored
                lastTap = nil
            }
            return events
        }
        switch state {
        case .idle:
            let s = Start(id: t.id, x: t.x, y: t.y, time: time)
            let nearEdge = t.x <= margin || t.x >= 1 - margin || t.y <= margin || t.y >= 1 - margin
            state = nearEdge || corner(s) != nil ? .armed(s) : .ignored
        case .armed(var s):
            if t.id != s.id { state = .ignored; return [] }
            let dx = t.x - s.x, dy = t.y - s.y
            if max(abs(dx), abs(dy)) < activation { return [] }
            s.moved = true
            // The direction of travel picks the edge, so corners work for both.
            if abs(dy) > abs(dx) {
                if s.x >= 1 - margin { return begin(.right, t.id, t.y) }
                if s.x <= margin { return begin(.left, t.id, t.y) }
                state = .ignored
            } else if s.y >= 1 - margin {
                return begin(.top, t.id, t.x)
            } else if s.y <= margin {
                if bottomSlides { return begin(.bottom, t.id, t.x) }
                if abs(dx) >= swipeDistance { state = .ignored; return [.swipe(right: dx > 0)] }
                state = .armed(s)
            } else {
                state = .ignored
            }
        case let .sliding(id, edge, last):
            if t.id != id { state = .ignored; return [.ended] }
            let now = edge == .top || edge == .bottom ? t.x : t.y
            state = .sliding(id: id, edge: edge, last: now)
            if now != last { return [.moved(now - last)] }
        case .ignored:
            break
        }
        return []
    }

    private mutating func begin(_ edge: SlideEdge, _ id: Int32, _ position: Float) -> [Event] {
        state = .sliding(id: id, edge: edge, last: position)
        return [.began(edge)]
    }

    private func corner(_ s: Start) -> Corner? {
        let left = s.x <= cornerSize, right = s.x >= 1 - cornerSize
        let bottom = s.y <= cornerSize, top = s.y >= 1 - cornerSize
        if top { return left ? .topLeft : right ? .topRight : nil }
        if bottom { return left ? .bottomLeft : right ? .bottomRight : abs(s.x - 0.5) <= 0.15 ? .bottomMiddle : nil }
        return nil
    }

    private mutating func tap(_ s: Start, at time: Double) -> [Event] {
        guard !s.moved, time - s.time <= tapTime, let c = corner(s) else { lastTap = nil; return [] }
        if let last = lastTap, last.corner == c, s.time - last.time <= doubleTapGap {
            lastTap = nil
            return [.doubleTap(c)]
        }
        lastTap = (c, time)
        return []
    }
}

/// Seconds to seek for a slide of `travel` trackpad widths (+ is forward).
/// Short slides move a few seconds; longer ones grow towards several percent of the item.
func seekOffset(travel: Double, duration: Double) -> Double {
    let x = min(abs(travel), 1)
    let seconds = 20 * x + 0.15 * duration * x * x * x
    return travel < 0 ? -seconds : seconds
}
