import SwiftUI

/// "2026 wrapped": tap-through story slides of your year, ending in a card you can share.
/// Fixed light colors on purpose: it's a poster, it looks the same in dark mode.
struct WrappedView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var shareImage: Image?

    private static let ink = Color(red: 0x3A / 255, green: 0x2A / 255, blue: 0x20 / 255)
    private static let fills: [UInt32] = [0xF9E46F, 0xD6E499, 0xFFE0C3, 0xFDB467, 0xF8FCE1, 0xFDB467]
    private let pageCount = 6

    var body: some View {
        let stats = model.wrapped
        ZStack {
            Color(hex: Self.fills[page]).ignoresSafeArea()

            slide(stats)
                .id(page)
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .padding(.horizontal, 28)

            // Tap left to go back, right to go on (not on the last slide, which has a button).
            HStack(spacing: 0) {
                Color.clear.contentShape(Rectangle()).frame(maxWidth: .infinity)
                    .onTapGesture { step(-1) }
                Color.clear.contentShape(Rectangle()).frame(maxWidth: .infinity)
                    .onTapGesture { step(1) }
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 110)
            .allowsHitTesting(page < pageCount - 1)

            VStack {
                HStack(spacing: 4) {
                    ForEach(0..<pageCount, id: \.self) { i in
                        Capsule().fill(Self.ink.opacity(i <= page ? 1 : 0.2)).frame(height: 4)
                    }
                }
                HStack {
                    Spacer()
                    CloseButton(onPhoto: true) { dismiss() }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .foregroundStyle(Self.ink)
        .onAppear {
            model.earn("wrapped")
            shareImage = render(stats)
        }
    }

    private func step(_ by: Int) {
        Haptics.light()
        withAnimation(Theme.Motion.spring) { page = max(0, min(pageCount - 1, page + by)) }
    }

    @ViewBuilder private func slide(_ stats: WrappedStats) -> some View {
        VStack(spacing: 12) {
            switch page {
            case 0:
                Text("GOOSEPICK").font(.system(size: 15, weight: .bold)).tracking(2)
                Text("2026\nwrapped").font(.system(size: 64, weight: .heavy)).tracking(-2)
                    .multilineTextAlignment(.center)
                GooseView(size: 120, tappable: false)
                Text("tap to see your year in food").gpText(.body)
            case 1:
                Text("this year you went on").gpText(.body)
                Text("\(stats.picks)").font(.system(size: 64, weight: .heavy))
                Text("picks").gpText(.title)
                Text("that's \(stats.picks * 23) minutes of swiping. worth it.").gpText(.body)
            case 2:
                Text("your top cuisine").gpText(.body)
                Text(stats.topCuisineEmoji).font(.system(size: 96))
                Text(stats.topCuisine).font(.system(size: 52, weight: .heavy))
                Text("\(stats.topCuisineCount) picks. noodles are a personality.").gpText(.body)
            case 3:
                Text("your most picked spot").gpText(.body)
                PlacePhotoView(photo: model.restaurant(named: stats.topSpot)?.photos.first)
                    .frame(width: 110, height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                Text(stats.topSpot).font(.system(size: 32, weight: .bold))
                Text("\(stats.topSpotVisits) visits. they should know your order.").gpText(.body)
            case 4:
                Text("your eating buddy").gpText(.body)
                AvatarView(friend: model.friend(stats.buddyID), size: 110)
                Text(model.friend(stats.buddyID)?.firstName ?? "Maya").font(.system(size: 32, weight: .bold))
                Text("\(stats.buddyMeals) meals together.").gpText(.body)
            default:
                WrappedShareCard(stats: stats, buddy: model.friend(stats.buddyID)?.firstName ?? "Maya", outfit: model.outfit)
                if let shareImage {
                    ShareLink(item: shareImage, preview: SharePreview("my 2026 GoosePick wrapped", image: shareImage)) {
                        Text("share to stories")
                            .gpText(.bodyBold)
                            .foregroundStyle(Color(hex: 0xFFFDF2))
                            .frame(width: 240, height: 54)
                            .background(Capsule().fill(Self.ink))
                    }
                }
            }
        }
        .multilineTextAlignment(.center)
    }

    private func render(_ stats: WrappedStats) -> Image? {
        let card = WrappedShareCard(stats: stats, buddy: model.friend(stats.buddyID)?.firstName ?? "Maya", outfit: model.outfit)
            .scaleEffect(1.5).frame(width: 360, height: 640)
            .background(Color(hex: 0xFDB467))
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3   // 1080 x 1920, Instagram story size
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}

/// The last slide, and the image that gets shared.
struct WrappedShareCard: View {
    let stats: WrappedStats
    let buddy: String
    let outfit: Outfit

    private let ink = Color(red: 0x3A / 255, green: 0x2A / 255, blue: 0x20 / 255)

    var body: some View {
        VStack(spacing: 10) {
            LogoText(size: 30)
            Text("MY 2026 WRAPPED").font(.system(size: 13, weight: .bold)).tracking(1.5)
            DressedGoose(outfit: outfit, size: 84)
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow { stat("picks", "\(stats.picks)", big: true); stat("cuisine", stats.topCuisine, big: true) }
                GridRow { stat("top spot", stats.topSpot, big: false); stat("buddy", buddy, big: false) }
            }
        }
        .foregroundStyle(ink)
        .padding(18)
        .frame(width: 240, height: 400)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(hex: 0xFFF8CE)))
    }

    private func stat(_ label: String, _ value: String, big: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 12))
            Text(value).font(.system(size: big ? 20 : 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
