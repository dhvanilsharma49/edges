import SwiftUI

private let accent = Color(red: 0.95, green: 0.50, blue: 0.28)
private let dim = Color.white.opacity(0.6)

struct PanelView: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(spacing: 12) {
            header
            pad
            HStack(spacing: 12) {
                tile("waveform", "Haptics", Settings.haptics.title) {
                    let next = (Settings.haptics.rawValue + 1) % Haptics.allCases.count
                    Settings.hapticStrength = Double(next) / 4
                    Settings.haptics.play()
                    model.changed()
                }
                tile("viewfinder", "Corners", cornerSummary) { model.openMenu(.corners) }
            }
            HStack(spacing: 12) {
                tile("rectangle.bottomthird.inset.filled", "Bottom edge", bottomSummary) { model.openMenu(.media) }
                tile("light.max", "Key light", keyLightSummary) { model.openMenu(.edge(.top)) }
            }
            BarSlider(icon: "waveform.path", title: "Haptic strength", range: 0...1, value: Settings.hapticStrength,
                      label: { $0 == 0 ? "Off" : "\(Int(($0 * 100).rounded()))%" }) {
                let before = Settings.haptics
                Settings.hapticStrength = $0
                if Settings.haptics != before { Settings.haptics.play() }    // a sample at each new strength
                model.changed()
            }
            BarSlider(icon: "gauge.with.needle", title: "Sensitivity", range: 0.5...3, value: Settings.sensitivity,
                      label: { String(format: "%.2f×", $0) }) {
                Settings.sensitivity = $0; model.changed()
            }
            BarSlider(icon: "arrow.left.and.right", title: "Edge width", range: 0.03...0.15, value: Settings.edgeWidth,
                      label: { String(format: "%.1f%%", $0 * 100) }) {
                Settings.edgeWidth = $0; model.changed()
            }
            HStack(spacing: 10) {
                round("slider.horizontal.3", "Gesture settings") { model.openMenu(.settings) }
                Spacer()
                round("ellipsis", "More") { model.openMenu(.more) }
                round("power", "Quit Edges") { NSApp.terminate(nil) }
            }
        }
        .padding(16)
        .frame(width: 340)
        .foregroundStyle(.white)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "rectangle.righthalf.inset.filled").font(.system(size: 16)).foregroundStyle(accent)
                .frame(width: 32, height: 32).glassCard(9, 0.05)
            Text("Edges").font(.system(size: 16, weight: .bold))
            Spacer()
            HStack(spacing: 6) {
                Circle().fill(model.ready ? .green : .orange).frame(width: 8, height: 8)
                Text(model.ready ? "Ready" : "Needs access").font(.system(size: 12, weight: .semibold)).foregroundStyle(dim)
            }
            .padding(.horizontal, 10).padding(.vertical, 6).glassCard(14, 0.07)
            .onTapGesture { if !model.ready { model.openMenu(.more) } }
        }
    }

    /// A picture of the trackpad: each edge shows what it does.
    private var pad: some View {
        HStack(spacing: 8) {
            column(.left, .orange)
            VStack {
                HStack {
                    dot(.topLeft)
                    Spacer()
                    Button { model.openMenu(.edge(.top)) } label: {
                        Label(Settings.slider(.top) == .keyboard ? "Key light" : Settings.slider(.top).title,
                              systemImage: Settings.slider(.top).symbol)
                    }.buttonStyle(.plain)
                    Spacer()
                    dot(.topRight)
                }
                .padding(.horizontal, 10).frame(height: 30).glassCard(15, 0.07)
                Spacer()
                Text(model.message).font(.system(size: 12, weight: .semibold)).foregroundStyle(dim)
                Spacer()
                HStack {
                    dot(.bottomLeft)
                    Spacer()
                    if [.none, .seek].contains(Settings.slider(.bottom)) {
                        media("backward.fill", "previous")
                        media("play.fill", "play")
                        media("forward.fill", "next")
                    } else {
                        Button { model.openMenu(.media) } label: {
                            Label(Settings.slider(.bottom).title, systemImage: Settings.slider(.bottom).symbol)
                        }.buttonStyle(.plain)
                    }
                    Spacer()
                    dot(.bottomRight)
                }
                .padding(.horizontal, 10).frame(height: 30).glassCard(15, 0.07)
            }
            .font(.system(size: 12, weight: .semibold)).foregroundStyle(dim)
            column(.right, .teal)
        }
        .padding(8).frame(height: 168).glassCard(20, 0.07)
    }

    private func column(_ edge: SlideEdge, _ color: Color) -> some View {
        let slider = Settings.slider(edge)
        let level = CGFloat(model.levels[edge] ?? 0)
        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.white.opacity(0.07)
                LinearGradient(colors: [color.opacity(0.65), color], startPoint: .top, endPoint: .bottom)
                    .frame(height: geo.size.height * level)
                VStack {
                    Text(slider == .none || slider.isStepped ? "–" : "\(Int((level * 100).rounded()))").font(.system(size: 11, weight: .bold))
                    Spacer()
                    Image(systemName: slider.symbol).font(.system(size: 13))
                }.padding(.vertical, 9)
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
            .gesture(DragGesture(minimumDistance: 0).onChanged {
                let v = Float(1 - min(1, max(0, $0.location.y / geo.size.height)))
                slider.set(v)
                if slider != .none && !slider.isStepped { model.levels[edge] = v }
            })
        }
        .frame(width: 32)
        .help(slider.title)
    }

    private func dot(_ corner: Corner) -> some View {
        let set = Settings.get("tap." + corner.rawValue) != "none"
        return Button { model.openMenu(.corner(corner)) } label: {
            Circle().strokeBorder(set ? accent : .white.opacity(0.25), lineWidth: 2).frame(width: 10, height: 10)
                .frame(width: 16, height: 16).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Action.title(Settings.get("tap." + corner.rawValue)))
    }

    private func media(_ symbol: String, _ action: String) -> some View {
        Button { Action.run(action) } label: {
            Image(systemName: symbol).font(.system(size: 10)).frame(width: 28, height: 24).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private var cornerSummary: String {
        let n = Corner.allCases.filter { $0 != .bottomMiddle && Settings.get("tap." + $0.rawValue) != "none" }.count
        return n == 1 ? "1 corner set" : "\(n) corners set"
    }
    private var bottomSummary: String {
        let slider = Settings.slider(.bottom)
        if slider != .none { return slider.title }
        return ["swipe.left", "swipe.right", "tap.bottomMiddle"].allSatisfy { Settings.get($0) == "none" } ? "Off" : "Swipes"
    }
    private var keyLightSummary: String {
        SlideEdge.allCases.first { Settings.slider($0) == .keyboard }.map { "\($0.rawValue.capitalized) edge" } ?? "Off"
    }

    private func tile(_ symbol: String, _ title: String, _ detail: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).frame(width: 34, height: 34)
                    .background(Circle().fill(accent.gradient))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 13, weight: .bold))
                    Text(detail).font(.system(size: 11, weight: .medium)).foregroundStyle(accent)
                }
                Spacer(minLength: 0)
            }
            .lineLimit(1).minimumScaleFactor(0.85)
            .padding(8).frame(maxWidth: .infinity).glassCard(20, 0.07)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func round(_ symbol: String, _ help: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
                .frame(width: 32, height: 32).glassCard(16, 0.07).contentShape(Circle())
        }.buttonStyle(.plain).help(help)
    }
}

/// A wide bar that is itself the slider.
private struct BarSlider: View {
    let icon: String, title: String
    let range: ClosedRange<Double>, value: Double
    let label: (Double) -> String
    let set: (Double) -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(.white.opacity(0.09))
                    .frame(width: geo.size.width * (value - range.lowerBound) / (range.upperBound - range.lowerBound))
                HStack(spacing: 10) {
                    Image(systemName: icon).frame(width: 18)
                    Text(title).font(.system(size: 13, weight: .bold))
                    Spacer()
                    Text(label(value)).font(.system(size: 12, weight: .semibold)).foregroundStyle(dim)
                }.padding(.horizontal, 14)
            }
            .frame(height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .glassCard(16, 0.05)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged {
                let part = min(1, max(0, $0.location.x / geo.size.width))
                set(range.lowerBound + part * (range.upperBound - range.lowerBound))
            })
        }
        .frame(height: 42)
    }
}
