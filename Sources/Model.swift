import AppKit

enum Haptics: Int, CaseIterable {
    case off, soft, medium, strong, max
    var title: String { ["Off", "Soft", "Medium", "Strong", "Max"][rawValue] }

    /// The motor only has a few fixed pulses, so the top step plays the hardest one twice.
    func play(end: Bool = false) {
        let pulses: [Actuator.Pulse?] = [nil, .soft, .medium, .hard, .hard]
        guard let pulse = pulses[rawValue] else { return }
        Actuator.play(end ? .hard : pulse)
        if self == .max { DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { Actuator.play(pulse) } }
    }
}

/// What the panel shows. The app keeps it current.
final class Model: ObservableObject {
    @Published var levels: [SlideEdge: Float] = [:]
    @Published var message = "Slide an edge"
    @Published var ready = false
    @Published var version = 0          // bumped when a setting changes, to redraw

    var openMenu: (PanelMenu) -> Void = { _ in }

    func refresh() {
        for edge in SlideEdge.allCases { levels[edge] = Settings.slider(edge).get() }
    }
    func changed() { version += 1; refresh() }
}

enum PanelMenu {
    case settings, more, corners, media, edge(SlideEdge), corner(Corner)
}
