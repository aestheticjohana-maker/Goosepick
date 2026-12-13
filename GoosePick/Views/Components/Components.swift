import SwiftUI

// MARK: - Buttons

/// The one main button per screen. Crayon text on Beak.
struct BeakButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .gpText(.bodyBold)
            .foregroundStyle(isEnabled ? Theme.Colors.onBeak : Theme.Colors.hatGray)
            .frame(maxWidth: .infinity, minHeight: Theme.Layout.buttonHeight)
            .background(
                Capsule().fill(isEnabled
                               ? (configuration.isPressed ? Theme.Colors.deepBeak : Theme.Colors.beak)
                               : Theme.Colors.hatLight)
            )
            .scaleEffect(configuration.isPressed ? Theme.Motion.buttonPressScale : 1)
            .animation(Theme.Motion.spring, value: configuration.isPressed)
    }
}

/// Secondary buttons: outlined, never orange-filled.
struct OutlineButtonStyle: ButtonStyle {
    var onPhoto = false

    func makeBody(configuration: Configuration) -> some View {
        let color = onPhoto ? Theme.Colors.onPhoto : Theme.Colors.crayon
        configuration.label
            .gpText(.bodyBold)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: Theme.Layout.buttonHeight)
            .background(Capsule().strokeBorder(color.opacity(0.85), lineWidth: 1.5))
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? Theme.Motion.buttonPressScale : 1)
            .animation(Theme.Motion.spring, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == BeakButtonStyle {
    static var beak: BeakButtonStyle { BeakButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var outline: OutlineButtonStyle { OutlineButtonStyle() }
    static var outlineOnPhoto: OutlineButtonStyle { OutlineButtonStyle(onPhoto: true) }
}

// MARK: - Chips

struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.light(); action() }) {
            Text(label)
                .gpText(.body)
                .foregroundStyle(Theme.Colors.crayon)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(selected ? Theme.Colors.creamsicle : Theme.Colors.cream))
                .overlay(Capsule().strokeBorder(selected ? Theme.Colors.deepBeak.opacity(0.5) : .clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0; y += rowHeight + spacing; rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX; y += rowHeight + spacing; rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Avatars

/// A friend's face, or their initials in Crayon on a Creamsicle circle.
/// `progress` draws a ring that fills as they swipe (nil = no ring).
struct AvatarView: View {
    let friend: Friend?
    var size: CGFloat = Theme.Layout.avatarSize
    var progress: Double? = nil
    var dimmed = false

    var body: some View {
        ZStack {
            if let friend {
                Circle().fill(Theme.Colors.creamsicle)
                Text(friend.initials)
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(Theme.Colors.crayon)
            } else {
                Circle().strokeBorder(Theme.Colors.hatLight, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }
            if let progress {
                Circle()
                    .stroke(Theme.Colors.hatLight.opacity(0.6), lineWidth: 2.5)
                    .padding(-4)
                Circle()
                    .trim(from: 0, to: max(0, min(1, progress)))
                    .stroke(Theme.Colors.beak, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(-4)
                    .animation(Theme.Motion.spring, value: progress)
            }
        }
        .frame(width: size, height: size)
        .opacity(dimmed ? 0.45 : 1)
        .accessibilityLabel(friend?.firstName ?? "empty spot")
    }
}

/// Up to 5 faces in a stack, then a "+6" bubble. Holds up for groups of 30.
struct AvatarStack: View {
    let people: [Participant]
    var size: CGFloat = 28
    var showProgress = false
    var deckSize = 1

    var body: some View {
        let shown = Array(people.prefix(Theme.Layout.maxVisibleAvatars))
        let extra = people.count - shown.count
        HStack(spacing: showProgress ? 4 : -size * 0.3) {
            ForEach(shown) { p in
                AvatarView(friend: p.friend, size: size,
                           progress: showProgress ? (p.finished ? 1 : Double(p.swipedCount) / Double(max(deckSize, 1))) : nil)
                    .overlay {
                        if !showProgress { Circle().stroke(Theme.Colors.feather, lineWidth: 2) }
                    }
            }
            if extra > 0 {
                Text("+\(extra)")
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(Theme.Colors.crayon)
                    .frame(width: size, height: size)
                    .background(Circle().fill(Theme.Colors.cream))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(people.map(\.friend.firstName).joined(separator: ", "))
    }
}

// MARK: - Countdown

/// "8:42". Turns Beak in the last minute. No red, ever.
struct CountdownText: View {
    let endsAt: Date?
    var onPhoto = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let left = max(0, Int((endsAt ?? context.date).timeIntervalSince(context.date).rounded(.up)))
            Text(String(format: "%d:%02d", left / 60, left % 60))
                .tabular()
                .gpText(.bodyBold)
                .foregroundStyle(left <= 60 ? Theme.Colors.beak : (onPhoto ? Theme.Colors.onPhoto : Theme.Colors.crayon))
                .accessibilityLabel("\(left / 60) minutes \(left % 60) seconds left")
        }
    }
}

// MARK: - The goose

/// The walking goose from the app icon. Never smaller than 32 pt.
struct GooseView: View {
    var size: CGFloat = 80
    var body: some View {
        Image("Goose")
            .resizable()
            .scaledToFit()
            .frame(width: max(size, Theme.Layout.minGooseSize), height: max(size, Theme.Layout.minGooseSize))
            .accessibilityHidden(true)
    }
}

// MARK: - Photos

/// A restaurant photo. Sample data draws a warm gradient with a food emoji
/// until real Google Places photos are wired in.
struct PlacePhotoView: View {
    let photo: RestaurantPhoto?

    var body: some View {
        switch photo {
        case .remote(let url, _):
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    ShimmerBlock()
                }
            }
        case .placeholder(let symbol, let hue):
            ZStack {
                LinearGradient(
                    colors: [Color(hue: hue, saturation: 0.45, brightness: 0.55),
                             Color(hue: (hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.3)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                Text(symbol).font(.system(size: 120))
                    .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
                    .offset(y: -60)
            }
        case .none:
            ShimmerBlock()
        }
    }
}

/// Loading state: a gray photo-shaped block with a soft shimmer. No spinner.
struct ShimmerBlock: View {
    @State private var phase: CGFloat = -1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            Theme.Colors.hatLight
                .overlay(
                    LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: geo.size.width * 0.6)
                        .offset(x: phase * geo.size.width)
                        .opacity(reduceMotion ? 0 : 1)
                )
                .clipped()
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) { phase = 1.2 }
        }
    }
}
