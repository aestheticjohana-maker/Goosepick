import SwiftUI

/// The swipe screen. The whole screen is the photo. No buttons by default:
/// swipe right for goose (yes), left for duck (no), up for more, tap for more photos.
struct SwipeView: View {
    let session: PickSession
    let leave: () -> Void

    @State private var drag: CGSize = .zero
    @State private var isFlying = false
    @State private var photoIndex = 0
    @State private var pastThreshold = false
    @State private var detailsFor: Restaurant?
    @State private var gooseReaction: GooseReaction?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let threshold = Theme.Motion.swipeThreshold

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.Colors.feather.ignoresSafeArea()

                if let next = session.nextCard {
                    SwipeCard(place: next, photoIndex: 0, dragX: 0, filters: session.settings.dietary)
                        .scaleEffect(0.95)
                        .opacity(0.6)
                }

                if let card = session.currentCard {
                    SwipeCard(place: card, photoIndex: photoIndex, dragX: drag.width, filters: session.settings.dietary,
                              onInfo: { detailsFor = card })
                        .offset(drag)
                        .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag.width / 22)), anchor: .bottom)
                        .opacity(reduceMotion && isFlying ? 0 : 1)
                        .id(card.id)
                        .onTapGesture {
                            guard card.photos.count > 1 else { return }
                            photoIndex = (photoIndex + 1) % card.photos.count
                        }
                        .gesture(dragGesture(screenWidth: geo.size.width, card: card))
                        .accessibilityElement(children: .combine)
                        .accessibilityHint("swipe right for goose, left for duck")
                        .accessibilityAction(named: "goose (yes)") { commit(.goose, width: geo.size.width) }
                        .accessibilityAction(named: "duck (no)") { commit(.duck, width: geo.size.width) }
                        .accessibilityAction(named: "more about this place") { detailsFor = card }
                }

                VStack {
                    topBar
                    Spacer()
                    HStack(alignment: .bottom) {
                        undoButton
                        Spacer()
                        // Reacts to every swipe: hops for goose, shakes its head for duck.
                        GooseView(size: 64, bubbleOnLeft: true, reaction: gooseReaction)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
            }
        }
        .sheet(item: $detailsFor) { place in
            PlaceDetailsSheet(place: place)
                .presentationDetents([.medium])
        }
    }

    // MARK: Top bar: progress, friends, countdown

    private var topBar: some View {
        HStack(spacing: 12) {
            Text("\(min(session.index + 1, session.deck.count)) of \(session.deck.count)")
                .tabular()
                .gpText(.bodyBold)
                .foregroundStyle(Theme.Colors.onPhoto)

            Spacer()
            AvatarStack(people: session.participants.filter { !$0.isMe && !$0.left },
                        size: 22, showProgress: true, deckSize: session.deck.count)
            Spacer()

            CountdownText(endsAt: session.endsAt, onPhoto: true)

            Menu {
                Button("leave pick", role: .destructive, action: leave)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.Colors.onPhoto)
                    .frame(width: 32, height: 32)
            }
            .accessibilityLabel("more")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var undoButton: some View {
        Button {
            Haptics.light()
            photoIndex = 0
            session.undo()
        } label: {
            Image(systemName: "arrow.uturn.backward")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.Colors.hatGray)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.Colors.cream.opacity(0.9)))
        }
        .opacity(session.canUndo ? 1 : 0)
        .disabled(!session.canUndo)
        .accessibilityLabel("undo last swipe")
    }

    // MARK: Gesture

    private func dragGesture(screenWidth: CGFloat, card: Restaurant) -> some Gesture {
        DragGesture()
            .onChanged { value in
                guard !isFlying else { return }
                drag = value.translation
                let past = value.translation.width > threshold
                if past && !pastThreshold { Haptics.light() }   // light tap when it counts
                pastThreshold = past
            }
            .onEnded { value in
                guard !isFlying else { return }
                let t = value.translation
                let predicted = value.predictedEndTranslation
                if t.width > threshold || predicted.width > threshold * 2.2 {
                    commit(.goose, width: screenWidth)
                } else if t.width < -threshold || predicted.width < -threshold * 2.2 {
                    commit(.duck, width: screenWidth)
                } else if t.height < -100 && abs(t.width) < 70 {
                    withAnimation(Theme.Motion.spring) { drag = .zero }
                    detailsFor = card
                } else {
                    withAnimation(Theme.Motion.spring) { drag = .zero }
                }
                pastThreshold = false
            }
    }

    private func commit(_ vote: Vote, width: CGFloat) {
        isFlying = true
        gooseReaction = vote == .goose ? .yum() : .meh()
        let direction: CGFloat = vote == .goose ? 1 : -1
        withAnimation(reduceMotion ? Theme.Motion.fade : .easeOut(duration: 0.22)) {
            drag = CGSize(width: direction * width * 1.4, height: drag.height + 40)
        }
        Task {
            try? await Task.sleep(nanoseconds: 220_000_000)
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                session.swipe(vote)
                drag = .zero
                photoIndex = 0
                isFlying = false
            }
        }
    }
}

// MARK: - The card

struct SwipeCard: View {
    let place: Restaurant
    let photoIndex: Int
    let dragX: CGFloat
    var filters: Set<Dietary> = []
    /// Tap the info box to read what the place sells.
    var onInfo: () -> Void = {}

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            PlacePhotoView(photo: place.photos.isEmpty ? nil : place.photos[min(photoIndex, place.photos.count - 1)])
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 6) {
                Text(place.name)
                    .gpText(.title)
                    .foregroundStyle(Theme.Colors.onPhoto)
                Text(place.infoLine)
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.onPhoto.opacity(0.9))
                HStack(spacing: 8) {
                    Text(place.closesWithinAnHour ? "\(place.hoursText) · closes soon" : place.hoursText)
                        .gpText(.body)
                        .foregroundStyle(Theme.Colors.onPhoto.opacity(0.9))
                    // Quiet tag for the pick's dietary filters. Never says whose filter it was.
                    ForEach(filters.sorted { $0.rawValue < $1.rawValue }) { tag in
                        Text("\(tag.label) options")
                            .gpText(.small)
                            .foregroundStyle(Theme.Colors.onPhoto.opacity(0.7))
                    }
                }
                HStack {
                    // Photo credit. Google requires "Google Maps" and the photographer's name.
                    Text(creditLine)
                        .font(.system(size: Theme.TextStyle.credit.size))
                        .foregroundStyle(Theme.Colors.onPhoto.opacity(0.6))
                    Spacer()
                    Text("what they sell ›")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.Colors.creamsicle)
                }
                .padding(.top, 4)
            }
            .photoPanel()
            .contentShape(Rectangle())
            .onTapGesture { onInfo() }
            .accessibilityAddTraits(.isButton)
            .padding(.horizontal, 12)
            .padding(.bottom, 86)   // clears the undo button and the goose

            photoDots
        }
        // A flat orange tint grows as you drag toward goose.
        .overlay {
            Theme.Colors.beak
                .opacity(0.35 * Double(max(0, min(1, dragX / Theme.Motion.swipeThreshold))))
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .overlay(alignment: .top) { stamp }
        .clipped()
        .contentShape(Rectangle())
    }

    private var creditLine: String {
        switch place.photos.first {
        case .remote(_, let photographer): return "Google Maps · photo by \(photographer)"
        default: return place.sourceCredit
        }
    }

    /// "goose" or "duck" appears while dragging.
    @ViewBuilder private var stamp: some View {
        let amount = Double(min(1, abs(dragX) / Theme.Motion.swipeThreshold))
        if dragX != 0 {
            Text(dragX > 0 ? "goose" : "duck")
                .gpText(.bigMoment)
                .foregroundStyle(dragX > 0 ? Theme.Colors.beak : Theme.Colors.onPhoto)
                .opacity(amount)
                .padding(.top, 120)
                .allowsHitTesting(false)
        }
    }

    private var photoDots: some View {
        VStack {
            HStack(spacing: 4) {
                ForEach(0..<place.photos.count, id: \.self) { i in
                    Capsule()
                        .fill(Theme.Colors.onPhoto.opacity(i == photoIndex ? 0.95 : 0.35))
                        .frame(height: 3)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 58)
            Spacer()
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Swipe up for more

struct PlaceDetailsSheet: View {
    let place: Restaurant
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    PlacePhotoView(photo: place.photos.first)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.name).gpText(.title).foregroundStyle(Theme.Colors.crayon)
                        Text(place.infoLine).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    }
                }
                if !place.about.isEmpty {
                    Text(place.about).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                }
                if !place.popular.isEmpty {
                    Text("what's popular").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                    ForEach(Array(place.popular.enumerated()), id: \.offset) { i, item in
                        HStack(spacing: 12) {
                            Text("\(i + 1)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.Colors.crayon)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(Theme.Colors.creamsicle))
                            Text(item).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.Colors.feather))
                    }
                }
                Text("\(place.ratingCount) reviews · \(place.hoursText)")
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                if !place.dietary.isEmpty {
                    Text("has " + place.dietary.map(\.label).sorted().joined(separator: " · ") + " options")
                        .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                }
                // Guess: real menus, popular items and reviews come with Google Places data.
                Button("view on Google Maps") {
                    if let url = Links.googleMaps(for: place) { openURL(url) }
                }
                .buttonStyle(.outline)
                .padding(.top, 6)
            }
            .padding(Theme.Layout.screenPadding)
            .padding(.top, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.cream)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
