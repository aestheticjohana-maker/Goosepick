import SwiftUI

/// Draws an outfit on top of the goose picture. Uses the goose picture's own 320 x 320 grid,
/// so it lines up at any size. Parts can poke out above the picture (hats).
struct GooseOutfitView: View {
    let outfit: Outfit

    private static let ink = Color(red: 0x2A / 255, green: 0x21 / 255, blue: 0x1B / 255)
    private static let amber = Color(red: 0xFD / 255, green: 0xB4 / 255, blue: 0x67 / 255)
    private static let lemon = Color(red: 0xF9 / 255, green: 0xE4 / 255, blue: 0x6F / 255)
    private static let sage = Color(red: 0xD6 / 255, green: 0xE4 / 255, blue: 0x99 / 255)
    private static let pink = Color(red: 0xF9 / 255, green: 0xD5 / 255, blue: 0xDA / 255)

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 320
            ctx.scaleBy(x: k, y: k)
            func part(_ path: Path, _ fill: Color, line: CGFloat = 7) {
                ctx.fill(path, with: .color(fill))
                ctx.stroke(path, with: .color(Self.ink), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
            }
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

            switch outfit {
            case .none:
                break

            case .scarf:
                var wrap = Path()
                wrap.move(to: pt(124, 92))
                wrap.addQuadCurve(to: pt(206, 96), control: pt(162, 112))
                wrap.addLine(to: pt(210, 118))
                wrap.addQuadCurve(to: pt(122, 114), control: pt(164, 136))
                wrap.closeSubpath()
                part(wrap, Self.amber)
                var tail = Path()
                tail.move(to: pt(186, 112)); tail.addLine(to: pt(196, 158))
                tail.addLine(to: pt(176, 160)); tail.addLine(to: pt(170, 116)); tail.closeSubpath()
                part(tail, Self.amber)
                var stripes = Path()
                stripes.move(to: pt(140, 103)); stripes.addLine(to: pt(146, 121))
                stripes.move(to: pt(164, 108)); stripes.addLine(to: pt(168, 127))
                ctx.stroke(stripes, with: .color(Self.lemon), style: StrokeStyle(lineWidth: 6, lineCap: .round))

            case .chef:
                var puff = Path()
                puff.move(to: pt(126, 26))
                puff.addCurve(to: pt(132, -8), control1: pt(104, 18), control2: pt(108, -12))
                puff.addCurve(to: pt(176, -10), control1: pt(136, -30), control2: pt(172, -30))
                puff.addCurve(to: pt(184, 24), control1: pt(200, -14), control2: pt(204, 18))
                puff.closeSubpath()
                part(puff, .white)
                var band = Path()
                band.move(to: pt(126, 22)); band.addLine(to: pt(184, 20)); band.addLine(to: pt(186, 34))
                band.addQuadCurve(to: pt(126, 36), control: pt(156, 40)); band.closeSubpath()
                part(band, .white)

            case .beanie:
                var cap = Path()
                cap.move(to: pt(118, 34))
                cap.addCurve(to: pt(194, 30), control1: pt(116, -6), control2: pt(192, -10))
                cap.closeSubpath()
                part(cap, Self.sage)
                part(Path(roundedRect: CGRect(x: 112, y: 24, width: 88, height: 18), cornerRadius: 9), Self.lemon)
                part(Path(ellipseIn: CGRect(x: 145, y: -17, width: 22, height: 22)), Self.amber)

            case .bow:
                // Drawn at 1.45x around the knot so it reads at small sizes.
                ctx.translateBy(x: 156, y: 10); ctx.scaleBy(x: 1.45, y: 1.45); ctx.translateBy(x: -156, y: -10)
                var wings = Path()
                wings.move(to: pt(156, 10)); wings.addLine(to: pt(128, -6)); wings.addLine(to: pt(130, 28)); wings.closeSubpath()
                wings.move(to: pt(156, 10)); wings.addLine(to: pt(184, -6)); wings.addLine(to: pt(182, 28)); wings.closeSubpath()
                part(wings, Self.pink, line: 5)
                part(Path(ellipseIn: CGRect(x: 148, y: 2, width: 16, height: 16)), Self.amber, line: 4.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The goose picture with an outfit, no animation. For small spots like the closet and share cards.
struct DressedGoose: View {
    var outfit: Outfit
    var size: CGFloat

    var body: some View {
        Image("Goose")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .overlay { GooseOutfitView(outfit: outfit) }
    }
}
