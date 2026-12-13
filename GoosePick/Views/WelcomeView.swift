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

                Spacer()

                // Goose and name together, centered.
                VStack(spacing: 6) {
                    GooseView(size: 150, walk: .stroll)
                    LogoText(size: 60)
                    Text("swipe on food spots with friends.\nonly the ones everyone likes win.")
                        .gpText(.body)
                        .foregroundStyle(Theme.Colors.crayon.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                }
                .frame(maxWidth: .infinity)

                Spacer()
                Spacer()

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

// MARK: - Logo

/// "GoosePick" in chunky rounded letters: white fill, thick brown outline and a
/// solid drop underneath, like the goose drawing. SwiftUI has no text stroke,
/// so the outline is the same text drawn in brown around a ring of offsets.
struct LogoText: View {
    var size: CGFloat = 60
    private let outline = Color(red: 0x3A / 255, green: 0x2A / 255, blue: 0x20 / 255)

    var body: some View {
        let text = Text("GoosePick").font(Theme.Typography.logo(size: size))
        let w = size * 0.075
        ZStack {
            // Solid drop, then the outline ring.
            text.foregroundStyle(outline).offset(y: w * 1.1)
            ForEach(0..<16, id: \.self) { i in
                let a = Double(i) / 16 * 2 * .pi
                text.foregroundStyle(outline)
                    .offset(x: cos(a) * w, y: sin(a) * w)
            }
            text.foregroundStyle(Color.white)
        }
        .padding(w)
        .accessibilityElement()
        .accessibilityLabel("GoosePick")
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Scenery

/// Flat shapes only: a light blue sky, puffy white clouds, three rolling green hills,
/// grass tufts and a few daisies. In dark mode: night sky, stars and a crescent moon.
/// Drawn on a 390 x 844 grid and pinned to the bottom of the screen, so the hills
/// always sit under the buttons whatever the phone size.
struct WelcomeScenery: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        GeometryReader { geo in
            let s = geo.size.width / 390
            // Shift so the 844-tall design lines up with the bottom of the screen.
            let dy = geo.size.height - 844 * s
            let at: (CGFloat, CGFloat) -> CGPoint = { x, y in CGPoint(x: x * s, y: y * s + dy) }

            ZStack(alignment: .topLeading) {
                Theme.Colors.sky

                if dark {
                    ForEach(Array(stars.enumerated()), id: \.offset) { _, p in
                        Circle().fill(Theme.Colors.moon.opacity(0.8))
                            .frame(width: 3, height: 3)
                            .position(at(p.x, p.y))
                    }
                    // Crescent: a full circle with a sky-colored circle over one side.
                    Circle().fill(Theme.Colors.moon.opacity(0.92))
                        .frame(width: 68 * s, height: 68 * s).position(at(300, 250))
                    Circle().fill(Theme.Colors.sky)
                        .frame(width: 60 * s, height: 60 * s).position(at(314, 240))
                }

                ForEach(Array(clouds.enumerated()), id: \.offset) { _, c in
                    CloudBlob(width: c.width * s)
                        .foregroundStyle(Theme.Colors.cloud)
                        .compositingGroup()   // so overlapping bumps don't show darker seams
                        .opacity(dark ? 0.3 : 0.95)
                        .position(at(c.x + c.width / 2, c.y))
                }

                hill(start: (-10, 590), control: (110, 520), mid: (250, 560), end: (400, 540), at)
                    .fill(Theme.Colors.hillFar)
                hill(start: (-10, 650), control: (90, 596), mid: (210, 636), end: (400, 610), at)
                    .fill(Theme.Colors.hillMid)
                hill(start: (-10, 712), control: (150, 640), mid: (270, 690), end: (400, 676), at)
                    .fill(Theme.Colors.hillNear)

                tuftPath(lightTufts, at).stroke(Theme.Colors.grassLight, style: StrokeStyle(lineWidth: 2.6 * s, lineCap: .round))
                tuftPath(darkTufts, at).stroke(Theme.Colors.grassDark, style: StrokeStyle(lineWidth: 2.6 * s, lineCap: .round))

                ForEach(Array(daisies.enumerated()), id: \.offset) { _, p in
                    ZStack {
                        Circle().fill(Color.white).frame(width: 11 * s, height: 11 * s)
                        Circle().fill(Color(red: 0.96, green: 0.77, blue: 0.26)).frame(width: 4.4 * s, height: 4.4 * s)
                    }
                    .opacity(dark ? 0.55 : 1)
                    .position(at(p.x, p.y))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private struct Cloud { var x: CGFloat; var y: CGFloat; var width: CGFloat }
    private let clouds = [Cloud(x: 230, y: 268, width: 150), Cloud(x: -40, y: 300, width: 170),
                          Cloud(x: 260, y: 420, width: 150), Cloud(x: -30, y: 520, width: 210)]
    private let stars: [CGPoint] = [CGPoint(x: 40, y: 120), CGPoint(x: 90, y: 210), CGPoint(x: 200, y: 150), CGPoint(x: 350, y: 120),
                                    CGPoint(x: 250, y: 330), CGPoint(x: 30, y: 330), CGPoint(x: 150, y: 290), CGPoint(x: 330, y: 420)]
    private let lightTufts: [CGPoint] = [CGPoint(x: 34, y: 744), CGPoint(x: 300, y: 738), CGPoint(x: 190, y: 792),
                                         CGPoint(x: 60, y: 818), CGPoint(x: 330, y: 710)]
    private let darkTufts: [CGPoint] = [CGPoint(x: 96, y: 768), CGPoint(x: 352, y: 778), CGPoint(x: 250, y: 822),
                                        CGPoint(x: 140, y: 720), CGPoint(x: 230, y: 600), CGPoint(x: 90, y: 630), CGPoint(x: 320, y: 580)]
    private let daisies: [CGPoint] = [CGPoint(x: 70, y: 790), CGPoint(x: 318, y: 756), CGPoint(x: 205, y: 822), CGPoint(x: 150, y: 760)]

    /// A rolling hill: one curve, then a smooth mirror of it, then down past the bottom edge.
    private func hill(start: (CGFloat, CGFloat), control: (CGFloat, CGFloat), mid: (CGFloat, CGFloat),
                      end: (CGFloat, CGFloat), _ at: (CGFloat, CGFloat) -> CGPoint) -> Path {
        let mirrored = (2 * mid.0 - control.0, 2 * mid.1 - control.1)
        return Path { path in
            path.move(to: at(start.0, start.1))
            path.addQuadCurve(to: at(mid.0, mid.1), control: at(control.0, control.1))
            path.addQuadCurve(to: at(end.0, end.1), control: at(mirrored.0, mirrored.1))
            path.addLine(to: at(end.0, 900))
            path.addLine(to: at(start.0, 900))
            path.closeSubpath()
        }
    }

    /// Three little blades per tuft.
    private func tuftPath(_ points: [CGPoint], _ at: (CGFloat, CGFloat) -> CGPoint) -> Path {
        Path { path in
            for t in points {
                path.move(to: at(t.x - 5, t.y)); path.addLine(to: at(t.x - 2, t.y - 9))
                path.move(to: at(t.x, t.y)); path.addLine(to: at(t.x, t.y - 12))
                path.move(to: at(t.x + 5, t.y)); path.addLine(to: at(t.x + 2, t.y - 9))
            }
        }
    }
}

/// A puffy cloud: a rounded base with three bumps on top. Separate shapes, one color.
struct CloudBlob: View {
    var width: CGFloat
    var body: some View {
        let h = width * 0.5
        ZStack(alignment: .topLeading) {
            Capsule().frame(width: width, height: h * 0.44).offset(y: h * 0.56)
            Circle().frame(width: width * 0.34).offset(x: width * 0.15, y: h * 0.26)
            Circle().frame(width: width * 0.44).offset(x: width * 0.36)
            Circle().frame(width: width * 0.26).offset(x: width * 0.67, y: h * 0.36)
        }
        .frame(width: width, height: h, alignment: .topLeading)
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
    @State private var detailsFor: Restaurant?
    @State private var lockedHint: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let account = model.account {
                    HStack(spacing: 14) {
                        AvatarView(friend: account.asFriend, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(account.firstName).gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                            Text("@\(account.username)").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                        }
                        Spacer()
                        GooseView(size: 64)
                    }
                }

                HStack(spacing: 10) {
                    stat("\(model.wrapped.picks)", "picks")
                    stat("\(model.topSpots.count)", "spots ranked")
                    stat("\(model.bestStreak) wk", "best streak")
                }

                stickers
                closet
                topSpots

                Toggle(isOn: Binding(
                    get: { scheme == .dark },
                    set: { model.appearance = $0 ? .dark : .light }
                )) {
                    Text("dark mode").gpText(.body).foregroundStyle(Theme.Colors.crayon)
                }
                .tint(Theme.Colors.beak)

                if model.appearance != .system {
                    Button("match my phone") { model.appearance = .system }
                        .gpText(.small)
                        .foregroundStyle(Theme.Colors.deepBeak)
                }

                Button("log out") {
                    dismiss()
                    model.logOut()
                }
                .buttonStyle(.outline)
            }
            .padding(Theme.Layout.screenPadding)
            .padding(.top, 12)
        }
        .background(Theme.Colors.feather)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(item: $detailsFor) { PlaceDetailsSheet(place: $0) }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.Colors.crayon)
            Text(label).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.Colors.cream))
    }

    private func sectionTitle(_ title: String, _ detail: String) -> some View {
        HStack {
            Text(title).gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
            Spacer()
            Text(detail).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
        }
    }

    private var stickers: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("stickers", "\(model.earnedStickers.count) of \(Sticker.all.count)")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 14) {
                ForEach(Sticker.all) { sticker in
                    let earned = model.earnedStickers.contains(sticker.id)
                    VStack(spacing: 6) {
                        Text(sticker.icon)
                            .font(.system(size: 26))
                            .grayscale(earned ? 0 : 1)
                            .opacity(earned ? 1 : 0.45)
                            .frame(width: 58, height: 58)
                            .background(Circle().fill(earned ? sticker.fill : Color.clear))
                            .overlay(
                                Circle().strokeBorder(earned ? Theme.Colors.crayon : Theme.Colors.hatLight,
                                                      style: StrokeStyle(lineWidth: 3, dash: earned ? [] : [5, 4]))
                            )
                        Text(earned ? sticker.name : sticker.how)
                            .font(.system(size: 11))
                            .foregroundStyle(earned ? Theme.Colors.crayon : Theme.Colors.hatGray)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(earned ? "\(sticker.name), earned" : "\(sticker.name), locked: \(sticker.how)")
                }
            }
        }
    }

    private var closet: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("goose closet", lockedHint ?? "stickers unlock outfits")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Outfit.allCases) { outfit in
                        let unlocked = model.isUnlocked(outfit)
                        let on = model.outfit == outfit
                        Button {
                            Haptics.light()
                            if unlocked {
                                withAnimation(Theme.Motion.spring) { model.outfit = outfit }
                                lockedHint = nil
                            } else {
                                lockedHint = "earn \(outfit.stickersNeeded) stickers for the \(outfit.name)"
                            }
                        } label: {
                            VStack(spacing: 4) {
                                DressedGoose(outfit: outfit, size: 54)
                                    .padding(.top, 6)
                                Text(unlocked ? outfit.name : "🔒 \(outfit.stickersNeeded)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.Colors.crayon)
                            }
                            .frame(width: 82)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.Colors.cream))
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Theme.Colors.crayon : .clear, lineWidth: 2))
                            .opacity(unlocked ? 1 : 0.5)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(unlocked ? outfit.name : "\(outfit.name), locked")
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
        }
    }

    private var topSpots: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("your top spots").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
            VStack(spacing: 0) {
                ForEach(Array(model.topSpots.enumerated()), id: \.element) { index, name in
                    if index > 0 { Divider().overlay(Theme.Colors.hatLight) }
                    let place = model.restaurant(named: name)
                    Button { detailsFor = place } label: {
                        HStack(spacing: 12) {
                            Text("\(index + 1)").gpText(.bodyBold).foregroundStyle(Theme.Colors.deepBeak)
                                .frame(width: 20, alignment: .leading)
                            PlacePhotoView(photo: place?.photos.first)
                                .frame(width: 34, height: 34)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                            Text(name).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                            Spacer()
                        }
                        .padding(.vertical, 9)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius).fill(Theme.Colors.mist))
            .overlay(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius).strokeBorder(Theme.Colors.hatLight, lineWidth: 1.5))
        }
    }
}
