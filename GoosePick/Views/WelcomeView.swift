import SwiftUI

/// First screen when signed out: the name, the goose, a simple landscape, sign up and log in.
struct WelcomeView: View {
    @State private var authMode: AuthFlowView.Mode?

    var body: some View {
        ZStack {
            WelcomeScenery()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    ThemeToggle()
                }
                .padding(.top, 8)

                Text("GoosePick")
                    .font(.system(size: 48, weight: .heavy))
                    .tracking(-1.4)
                    .foregroundStyle(Theme.Colors.crayon)
                    .padding(.top, 40)
                Text("swipe on food spots with friends.\nonly the ones everyone likes win.")
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)

                Spacer()

                WaddlingGoose(size: 150)
                    .padding(.bottom, -8)

                VStack(spacing: Theme.Layout.gap) {
                    Button("sign up") {
                        Haptics.light()
                        authMode = .signUp
                    }
                    .buttonStyle(.beak)

                    Button {
                        Haptics.light()
                        authMode = .logIn
                    } label: {
                        Text("log in")
                            .gpText(.bodyBold)
                            .foregroundStyle(Theme.Colors.crayon)
                            .frame(maxWidth: .infinity, minHeight: Theme.Layout.buttonHeight)
                            .background(Capsule().fill(Theme.Colors.feather))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .fullScreenCover(item: $authMode) { mode in
            AuthFlowView(mode: mode)
        }
    }
}

/// Tap it and it waddles, same as on home.
private struct WaddlingGoose: View {
    var size: CGFloat
    @State private var waddle = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GooseView(size: size)
            .rotationEffect(.degrees(reduceMotion ? 0 : (waddle % 2 == 0 ? 0 : -8)), anchor: .bottom)
            .offset(x: reduceMotion ? 0 : CGFloat(waddle % 4 == 1 ? 6 : (waddle % 4 == 3 ? -6 : 0)))
            .onTapGesture {
                Haptics.light()
                Task {
                    for _ in 0..<4 {
                        withAnimation(Theme.Motion.bouncy) { waddle += 1 }
                        try? await Task.sleep(nanoseconds: 140_000_000)
                    }
                }
            }
    }
}

// MARK: - Scenery

/// Flat shapes only: sky, sun (moon in dark mode), clouds, two mountain ranges, grass hills.
/// Drawn on a 390 x 844 grid and pinned to the bottom of the screen, so the grass
/// always sits under the buttons whatever the phone size.
struct WelcomeScenery: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / 390
            // Shift so the 844-tall design lines up with the bottom of the screen.
            let dy = geo.size.height - 844 * s
            let at: (CGFloat, CGFloat) -> CGPoint = { x, y in CGPoint(x: x * s, y: y * s + dy) }

            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Theme.Colors.sky1, Theme.Colors.sky2], startPoint: .top, endPoint: .bottom)

                if scheme == .dark {
                    ForEach(Array(stars.enumerated()), id: \.offset) { _, p in
                        Circle().fill(Theme.Colors.crayon.opacity(0.8))
                            .frame(width: 3, height: 3)
                            .position(at(p.x, p.y))
                    }
                }

                Circle()
                    .fill(Theme.Colors.sun.opacity(0.88))
                    .frame(width: 80 * s, height: 80 * s)
                    .position(at(306, 300))

                Group {
                    Capsule().frame(width: 86 * s, height: 24 * s).position(at(83, 342))
                    Capsule().frame(width: 44 * s, height: 26 * s).position(at(84, 329))
                    Capsule().frame(width: 70 * s, height: 20 * s).position(at(285, 390))
                }
                .foregroundStyle(Theme.Colors.cloud.opacity(scheme == .dark ? 0.5 : 0.95))

                polygon([(-10, 610), (70, 470), (130, 540), (215, 420), (300, 530), (350, 480), (400, 540), (400, 900), (-10, 900)], at)
                    .fill(Theme.Colors.mountainFar)
                polygon([(195, 448), (215, 420), (236, 452), (222, 446), (214, 456), (205, 446)], at)
                    .fill(Theme.Colors.snow.opacity(0.9))
                polygon([(55, 495), (70, 470), (86, 489), (76, 486), (70, 494), (63, 488)], at)
                    .fill(Theme.Colors.snow.opacity(0.9))
                polygon([(-10, 640), (95, 520), (180, 610), (270, 515), (400, 640), (400, 900), (-10, 900)], at)
                    .fill(Theme.Colors.mountainNear)

                hill(start: (-10, 676), c1: (90, 626), m: (190, 664), c2: (290, 702), end: (400, 652), at)
                    .fill(Theme.Colors.grassBack)
                hill(start: (-10, 716), c1: (120, 676), m: (250, 708), c2: (380, 740), end: (400, 700), at)
                    .fill(Theme.Colors.grassFront)

                Path { path in
                    for t in tufts {
                        path.move(to: at(t.x - 6, t.y)); path.addLine(to: at(t.x - 2, t.y - 10))
                        path.move(to: at(t.x, t.y)); path.addLine(to: at(t.x, t.y - 13))
                        path.move(to: at(t.x + 6, t.y)); path.addLine(to: at(t.x + 2, t.y - 10))
                    }
                }
                .stroke(Theme.Colors.grassTuft, style: StrokeStyle(lineWidth: 3 * s, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private let stars: [CGPoint] = [CGPoint(x: 40, y: 120), CGPoint(x: 90, y: 210), CGPoint(x: 200, y: 150),
                                    CGPoint(x: 350, y: 120), CGPoint(x: 250, y: 250), CGPoint(x: 30, y: 330), CGPoint(x: 150, y: 300)]
    private let tufts: [CGPoint] = [CGPoint(x: 34, y: 740), CGPoint(x: 90, y: 770), CGPoint(x: 300, y: 735),
                                    CGPoint(x: 352, y: 775), CGPoint(x: 190, y: 790), CGPoint(x: 250, y: 820), CGPoint(x: 60, y: 815)]

    private func polygon(_ points: [(CGFloat, CGFloat)], _ at: (CGFloat, CGFloat) -> CGPoint) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: at(first.0, first.1))
            for p in points.dropFirst() { path.addLine(to: at(p.0, p.1)) }
            path.closeSubpath()
        }
    }

    /// A rolling hill: two curves, then down to well below the bottom edge.
    private func hill(start: (CGFloat, CGFloat), c1: (CGFloat, CGFloat), m: (CGFloat, CGFloat),
                      c2: (CGFloat, CGFloat), end: (CGFloat, CGFloat), _ at: (CGFloat, CGFloat) -> CGPoint) -> Path {
        Path { path in
            path.move(to: at(start.0, start.1))
            path.addQuadCurve(to: at(m.0, m.1), control: at(c1.0, c1.1))
            path.addQuadCurve(to: at(end.0, end.1), control: at(c2.0, c2.1))
            path.addLine(to: at(end.0, 900))
            path.addLine(to: at(start.0, 900))
            path.closeSubpath()
        }
    }
}

// MARK: - Light / dark switch

/// A small "dark mode" / "light mode" pill. Shown on welcome, sign up and home.
struct ThemeToggle: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let isDark = scheme == .dark
        Button {
            Haptics.light()
            model.appearance = isDark ? .light : .dark
        } label: {
            Label(isDark ? "light mode" : "dark mode", systemImage: isDark ? "sun.max" : "moon.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.crayon)
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(Capsule().fill(Theme.Colors.feather.opacity(0.85)))
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDark ? "switch to light mode" : "switch to dark mode")
    }
}

// MARK: - Profile sheet (from the circle on home)

struct ProfileSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let account = model.account {
                HStack(spacing: 14) {
                    AvatarView(friend: account.asFriend, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(account.firstName).gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                        Text("@\(account.username)").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    }
                }
            }

            Toggle(isOn: Binding(
                get: { scheme == .dark },
                set: { model.appearance = $0 ? .dark : .light }
            )) {
                Text("dark mode").gpText(.body).foregroundStyle(Theme.Colors.crayon)
            }
            .tint(Theme.Colors.beak)

            Button("match my phone") { model.appearance = .system }
                .gpText(.small)
                .foregroundStyle(Theme.Colors.deepBeak)
                .opacity(model.appearance == .system ? 0 : 1)

            Spacer()

            Button("log out") {
                dismiss()
                model.logOut()
            }
            .buttonStyle(.outline)
        }
        .padding(Theme.Layout.screenPadding)
        .padding(.top, 12)
        .background(Theme.Colors.feather)
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.visible)
    }
}
