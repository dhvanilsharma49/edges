import SwiftUI

extension Slider {
    var color: Color {
        switch self {
        case .volume: return .teal
        case .brightness: return .orange
        case .keyboard: return Color(red: 0.95, green: 0.50, blue: 0.28)
        case .seek, .scroll, .zoom, .tabs: return .indigo
        case .none: return .gray
        }
    }
    var symbol: String {
        switch self {
        case .volume: return "speaker.wave.2.fill"
        case .brightness: return "sun.max.fill"
        case .keyboard: return "keyboard"
        case .seek: return "forward.frame.fill"
        case .scroll: return "scroll"
        case .zoom: return "plus.magnifyingglass"
        case .tabs: return "square.on.square"
        case .none: return "minus"
        }
    }
}

/// The pill at the bottom of the screen: a level bar for slides, a label for everything else.
struct HUDView: View {
    enum Content {
        case level(Slider, Float)
        case note(String)
        case seek(position: Double, duration: Double, offset: Double)
    }
    let content: Content

    static func clock(_ seconds: Double) -> String {
        let t = Int(seconds.rounded())
        return t >= 3600 ? String(format: "%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60) : String(format: "%d:%02d", t / 60, t % 60)
    }

    var body: some View {
        Group {
            switch content {
            case let .level(slider, value):
                HStack(spacing: 12) {
                    Image(systemName: slider.symbol).font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(slider.color).frame(width: 24)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.14))
                            LinearGradient(colors: [slider.color.opacity(0.65), slider.color], startPoint: .leading, endPoint: .trailing)
                                .frame(width: geo.size.width * CGFloat(value))
                        }.clipShape(Capsule())
                    }.frame(height: 12)
                    Text("\(Int((value * 100).rounded()))").font(.system(size: 13, weight: .bold)).monospacedDigit()
                        .frame(width: 30, alignment: .trailing)
                }
            case let .seek(position, duration, offset):
                HStack(spacing: 10) {
                    Image(systemName: offset < 0 ? "backward.fill" : "forward.fill").foregroundStyle(Slider.seek.color)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.14))
                            Slider.seek.color.frame(width: geo.size.width * min(1, max(0, position / duration)))
                        }.clipShape(Capsule())
                    }.frame(height: 10)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(Self.clock(position)).font(.system(size: 13, weight: .bold))
                        Text((offset < 0 ? "−" : "+") + Self.clock(abs(offset))).font(.system(size: 10, weight: .semibold)).opacity(0.65)
                    }.monospacedDigit().frame(width: 56, alignment: .trailing)
                }
            case let .note(text):
                Text(text).font(.system(size: 14, weight: .bold)).lineLimit(1)
            }
        }
        .padding(.horizontal, 18)
        .frame(width: 300, height: 48)
        .foregroundStyle(.white)
        .background(WaveBackground().opacity(0.9))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.22)))
    }
}

/// A window that never takes focus or clicks.
final class HUD {
    private let window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 48),
                                 styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let host = NSHostingView(rootView: HUDView(content: .note("")))
    private var hideWork: DispatchWorkItem?

    init() {
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .screenSaver
        window.ignoresMouseEvents = true
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
    }

    func show(_ content: HUDView.Content) {
        host.rootView = HUDView(content: content)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main {
            let area = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: area.midX - 150, y: area.minY + 90))
        }
        window.alphaValue = 1
        window.orderFrontRegardless()
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.25; self?.window.animator().alphaValue = 0 },
                completionHandler: { if self?.window.alphaValue == 0 { self?.window.orderOut(nil) } })
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }
}
