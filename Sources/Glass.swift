import SwiftUI

/// Dark liquid ribbons behind the panel.
struct WaveBackground: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.09, green: 0.09, blue: 0.10)))

            // Each ribbon: top edge height, thickness, bend, colour.
            let ribbons: [(y: CGFloat, thick: CGFloat, bend: CGFloat, color: Color)] = [
                (0.02, 0.17, 0.16, Color(red: 0.80, green: 0.52, blue: 0.38)),
                (0.24, 0.14, -0.18, Color(red: 0.28, green: 0.58, blue: 0.62)),
                (0.45, 0.20, 0.20, Color(red: 0.74, green: 0.46, blue: 0.40)),
                (0.66, 0.15, -0.15, Color(red: 0.34, green: 0.66, blue: 0.68)),
                (0.86, 0.18, 0.13, Color(red: 0.62, green: 0.42, blue: 0.36)),
            ]
            for r in ribbons {
                let top = r.y * h, bottom = top + r.thick * h, bend = r.bend * h
                var path = Path()
                path.move(to: CGPoint(x: -40, y: top))
                path.addCurve(to: CGPoint(x: w + 40, y: top + bend * 0.3),
                              control1: CGPoint(x: w * 0.3, y: top - bend), control2: CGPoint(x: w * 0.65, y: top + bend))
                path.addLine(to: CGPoint(x: w + 40, y: bottom + bend * 0.3))
                path.addCurve(to: CGPoint(x: -40, y: bottom),
                              control1: CGPoint(x: w * 0.6, y: bottom + bend * 1.3), control2: CGPoint(x: w * 0.35, y: bottom - bend * 0.5))
                path.closeSubpath()

                ctx.drawLayer { layer in
                    layer.addFilter(.blur(radius: 5))
                    layer.fill(path, with: .linearGradient(
                        Gradient(colors: [r.color.opacity(0.95), r.color.opacity(0.35), .black.opacity(0.55)]),
                        startPoint: CGPoint(x: 0, y: top - abs(bend) / 2), endPoint: CGPoint(x: w * 0.3, y: bottom + abs(bend) / 2)))
                }
                // The glint along the crest.
                var crest = Path()
                crest.move(to: CGPoint(x: -40, y: top))
                crest.addCurve(to: CGPoint(x: w + 40, y: top + bend * 0.3),
                               control1: CGPoint(x: w * 0.3, y: top - bend), control2: CGPoint(x: w * 0.65, y: top + bend))
                ctx.drawLayer { layer in
                    layer.addFilter(.blur(radius: 1.5))
                    layer.stroke(crest, with: .linearGradient(
                        Gradient(colors: [.clear, .white.opacity(0.6), .clear]),
                        startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: w, y: top)), lineWidth: 2.5)
                }
            }
        }
    }
}

extension View {
    /// A pane of glass: tinted, lit from above, with a bright rim.
    func glassCard(_ radius: CGFloat, _ tint: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(
            shape.fill(.black.opacity(0.14))
                .overlay(shape.fill(LinearGradient(colors: [.white.opacity(tint + 0.06), .white.opacity(tint * 0.4), .white.opacity(tint)],
                                                   startPoint: .top, endPoint: .bottom)))
                .shadow(color: .black.opacity(0.35), radius: 6, y: 3))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.38), .white.opacity(0.05), .white.opacity(0.18)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing)))
    }
}
