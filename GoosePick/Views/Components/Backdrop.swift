import SwiftUI

/// Flat pastel shapes behind the pick (home) screen: a vine, lotus flowers,
/// a lily pad, swirls and seed pods. Drawn on a 390-wide grid, pinned to the top.
/// Purely decorative, flat colors only.
struct PickBackdrop: View {
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 390
            ctx.scaleBy(x: s, y: s)

            // Vine down the right side, with two leaves.
            var vine = Path()
            vine.move(to: CGPoint(x: 410, y: 300))
            vine.addCurve(to: CGPoint(x: 350, y: 540), control1: CGPoint(x: 320, y: 340), control2: CGPoint(x: 420, y: 470))
            vine.addCurve(to: CGPoint(x: 340, y: 880), control1: CGPoint(x: 280, y: 610), control2: CGPoint(x: 250, y: 760))
            ctx.stroke(vine, with: .color(Theme.Colors.vine), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            ctx.fill(Deco.leaf(at: CGPoint(x: 368, y: 470), degrees: 40), with: .color(Theme.Colors.leaf))
            ctx.fill(Deco.leaf(at: CGPoint(x: 300, y: 650), degrees: -35), with: .color(Theme.Colors.leaf))

            Deco.lotus(in: &ctx, at: CGPoint(x: 330, y: 395), scale: 0.95)
            Deco.pod(in: &ctx, at: CGPoint(x: 370, y: 300), r: 9)
            Deco.pod(in: &ctx, at: CGPoint(x: 388, y: 330), r: 7)

            Deco.lilyPad(in: &ctx, center: CGPoint(x: 20, y: 720), r: 82, degrees: 15)
            Deco.lotus(in: &ctx, at: CGPoint(x: 95, y: 790), scale: 0.62)
            ctx.stroke(Deco.spiral(center: CGPoint(x: 320, y: 760), r: 30, turns: 3),
                       with: .color(Theme.Colors.leaf), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            Deco.pod(in: &ctx, at: CGPoint(x: 30, y: 560), r: 8)
            Deco.pod(in: &ctx, at: CGPoint(x: 52, y: 590), r: 6)

            Deco.dot(in: &ctx, CGPoint(x: 200, y: 690), r: 4, Theme.Colors.lavender)
            Deco.dot(in: &ctx, CGPoint(x: 250, y: 820), r: 6, Theme.Colors.butter)
            Deco.dot(in: &ctx, CGPoint(x: 150, y: 560), r: 3, Theme.Colors.petal)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Small shapes for the top-right of the home header: a swirl, a little lotus, dots.
/// Sized for a 200 x 130 frame.
struct HeaderDeco: View {
    var body: some View {
        Canvas { ctx, _ in
            ctx.stroke(Deco.spiral(center: CGPoint(x: 42, y: 52), r: 18, turns: 3),
                       with: .color(Theme.Colors.petal), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            Deco.lotus(in: &ctx, at: CGPoint(x: 106, y: 104), scale: 0.42)
            Deco.dot(in: &ctx, CGPoint(x: 4, y: 32), r: 4, Theme.Colors.lavender)
            Deco.dot(in: &ctx, CGPoint(x: 78, y: 22), r: 3, Theme.Colors.feather)
            Deco.dot(in: &ctx, CGPoint(x: 140, y: 112), r: 4, Theme.Colors.leaf)
        }
        .frame(width: 200, height: 130)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum Deco {
    static func spiral(center c: CGPoint, r: CGFloat, turns: Double) -> Path {
        Path { p in
            let n = Int(60 * turns)
            for i in 0...n {
                let t = Double(i) / Double(n)
                let a = t * turns * 2 * .pi
                let pt = CGPoint(x: c.x + r * t * cos(a), y: c.y + r * t * sin(a))
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
    }

    static func leaf(at c: CGPoint, degrees: Double) -> Path {
        Path(ellipseIn: CGRect(x: -9, y: -20, width: 18, height: 40))
            .applying(CGAffineTransform(rotationAngle: degrees * .pi / 180))
            .applying(CGAffineTransform(translationX: c.x, y: c.y))
    }

    /// Petals fanned out from a base point, inner petals lighter, butter center.
    static func lotus(in ctx: inout GraphicsContext, at base: CGPoint, scale k: CGFloat) {
        func petals(_ angles: [Double], rx: CGFloat, ry: CGFloat, lift: CGFloat) -> Path {
            var path = Path()
            for a in angles {
                path.addPath(Path(ellipseIn: CGRect(x: -rx, y: -lift - ry, width: rx * 2, height: ry * 2))
                    .applying(CGAffineTransform(rotationAngle: a * .pi / 180)))
            }
            return path.applying(CGAffineTransform(scaleX: k, y: k).concatenating(CGAffineTransform(translationX: base.x, y: base.y)))
        }
        ctx.fill(petals([-62, -31, 0, 31, 62], rx: 14, ry: 33, lift: 32), with: .color(Theme.Colors.petal))
        ctx.fill(petals([-30, 0, 30], rx: 10, ry: 25, lift: 26), with: .color(Theme.Colors.blush))
        let center = Path(ellipseIn: CGRect(x: -16, y: -13, width: 32, height: 14))
            .applying(CGAffineTransform(scaleX: k, y: k).concatenating(CGAffineTransform(translationX: base.x, y: base.y)))
        ctx.fill(center, with: .color(Theme.Colors.butter))
    }

    /// A round pad with a notch, and veins.
    static func lilyPad(in ctx: inout GraphicsContext, center c: CGPoint, r: CGFloat, degrees: Double) {
        let rotate = CGAffineTransform(translationX: -c.x, y: -c.y)
            .concatenating(CGAffineTransform(rotationAngle: degrees * .pi / 180))
            .concatenating(CGAffineTransform(translationX: c.x, y: c.y))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(Theme.Colors.leaf))
        var notch = Path()
        notch.move(to: c)
        notch.addLine(to: CGPoint(x: c.x + r + 2, y: c.y - r * 0.28))
        notch.addLine(to: CGPoint(x: c.x + r + 2, y: c.y + r * 0.04))
        notch.closeSubpath()
        ctx.fill(notch.applying(rotate), with: .color(Theme.Colors.feather))
        var veins = Path()
        for a in [150.0, 195, 240, 285, 330] {
            let t = a * .pi / 180
            veins.move(to: c)
            veins.addLine(to: CGPoint(x: c.x + cos(t) * r * 0.78, y: c.y + sin(t) * r * 0.78))
        }
        ctx.stroke(veins.applying(rotate), with: .color(Theme.Colors.mint), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }

    /// A round seed pod with a little curved line.
    static func pod(in ctx: inout GraphicsContext, at c: CGPoint, r: CGFloat) {
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(Theme.Colors.leaf))
        var line = Path()
        line.move(to: CGPoint(x: c.x - r * 0.7, y: c.y))
        line.addQuadCurve(to: CGPoint(x: c.x + r * 0.7, y: c.y), control: CGPoint(x: c.x, y: c.y - r * 0.6))
        ctx.stroke(line, with: .color(Theme.Colors.mint), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }

    static func dot(in ctx: inout GraphicsContext, _ c: CGPoint, r: CGFloat, _ color: Color) {
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(color))
    }
}
