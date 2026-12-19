import AppKit

enum Haptics: String, CaseIterable {
    case off, light, strong
    var title: String { rawValue.capitalized }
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
