import SwiftUI

// MARK: - Duck, duck, goose

/// The top places flash past ("duck... duck...") and land on the winner ("goose!").
/// About two seconds. Skipped (straight to the winner) when Reduce Motion is on.
struct DuckDuckGooseFlash: View {
    let places: [Restaurant]
    let winner: Restaurant
    let done: () -> Void

    @State private var step = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var sequence: [Restaurant] {
        var ducks = Array(places.filter { $0.id != winner.id }.prefix(3))
        // At least two ducks before the goose, even with only two places.
        if ducks.count == 1 { ducks.append(ducks[0]) }
        return ducks + [winner]
    }

    var body: some View {
        let seq = sequence
        let current = seq[min(step, seq.count - 1)]
        let isGoose = step >= seq.count - 1

        ZStack {
            PlacePhotoView(photo: current.photos.first)
                .ignoresSafeArea()
                                .id(current.id + "\(step)")
                .transition(.opacity)

            VStack(spacing: 12) {
                Text(isGoose ? "goose!" : "duck...")
                    .gpText(.bigMoment)
                    .foregroundStyle(isGoose ? Theme.Colors.beak : Theme.Colors.onPhoto)
                Text(current.name)
                    .gpText(.title)
                    .foregroundStyle(Theme.Colors.onPhoto)
            }
        }
        .task {
            if reduceMotion { done(); return }
            for i in 0..<seq.count {
                withAnimation(.easeOut(duration: 0.15)) { step = i }
                if i < seq.count - 1 { Haptics.light() }
                try? await Task.sleep(nanoseconds: i < seq.count - 1 ? 480_000_000 : 650_000_000)
            }
            done()
        }
    }
}

// MARK: - Match reveal

struct RevealView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppModel.self) private var model

    let session: PickSession
    let reveal: PickSession.Reveal
    let close: () -> Void

    @State private var flashDone = false
    @State private var landed = false
    @State private var showBackups = false
    @State private var detailsFor: Restaurant?
    @State private var shareImage: Image?

    private var place: Restaurant { reveal.winner.restaurant }

    var body: some View {
        ZStack {
            if !flashDone {
                DuckDuckGooseFlash(places: reveal.flashPlaces, winner: place) {
                    flashDone = true
                }
            } else {
                winnerScreen
            }
        }
        .sheet(item: $detailsFor) { place in
            PlaceDetailsSheet(place: place)
        }
        .sheet(isPresented: $showBackups) {
            BackupsSheet(session: session, reveal: reveal)
                .presentationDetents([.medium, .large])
        }
    }

    private var winnerScreen: some View {
        ZStack(alignment: .bottomLeading) {
            PlacePhotoView(photo: place.photos.first)
                .ignoresSafeArea()
                .scaleEffect(landed || reduceMotion ? 1 : 0.6)
                .opacity(landed ? 1 : 0)

            VStack(alignment: .leading, spacing: 8) {
                Text(PickResolver.headline(yes: reveal.winner.yesCount, of: reveal.voters))
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.onPhoto.opacity(0.9))
                Button {
                    detailsFor = place
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.name)
                            .gpText(.bigMoment)
                            .foregroundStyle(Theme.Colors.onPhoto)
                            .multilineTextAlignment(.leading)
                        Text("what they sell ›")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.Colors.creamsicle)
                    }
                }
                .buttonStyle(.plain)
                .offset(y: landed ? 0 : 30)
                .opacity(landed ? 1 : 0)
                .animation(Theme.Motion.reveal.delay(0.2), value: landed)
                Text(PickResolver.likeLine(for: reveal.winner, voters: reveal.voters, showNames: session.settings.showWhoLiked))
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.onPhoto.opacity(0.75))

                HStack(spacing: Theme.Layout.gap) {
                    Button("open in Maps") {
                        if let url = Links.maps(for: place) { openURL(url) }
                    }
                    .buttonStyle(.beak)
                    Button("call") {
                        if let url = Links.call(place) { openURL(url) }
                    }
                    .buttonStyle(.outlineOnPhoto)
                    .frame(width: 110)
                    .disabled(place.phone == nil)
                }
                .padding(.top, 12)

                Button {
                    showBackups = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.up")
                        Text(reveal.backups.isEmpty ? "save this group" : "backups")
                    }
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.onPhoto.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                }
            }
            .photoPanel(padding: 18)
            .padding(.horizontal, 12)
            .padding(.bottom, 12)

            VStack {
                HStack {
                    CloseButton(onPhoto: true, action: close)
                    Spacer()
                    if let shareImage {
                        ShareLink(item: shareImage, preview: SharePreview("we're eating at \(place.name)", image: shareImage)) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Theme.Colors.onPhoto)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Theme.Colors.feather))
                        }
                        .accessibilityLabel("share")
                    }
                }
                HStack {
                    Spacer()
                    // Dances in the corner, never over the food.
                    GooseView(size: 90, dancing: true, bubbleOnLeft: true)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.height < -60 { showBackups = true }
        })
        .onAppear {
            shareImage = renderShareImage()
            Haptics.success()
            withAnimation(reduceMotion ? Theme.Motion.fade : Theme.Motion.reveal) { landed = true }
        }
    }

    /// A story-sized card (1080 x 1920) for Instagram stories or the group chat.
    /// Free marketing, so it should look good. The share sheet has "Instagram" and "Save Image".
    private func renderShareImage() -> Image {
        let people = session.participants.filter { !$0.left }
        let renderer = ImageRenderer(content: StoryCard(place: place, people: people, outfit: model.outfit))
        renderer.scale = 3
        if let ui = renderer.uiImage { return Image(uiImage: ui) }
        return Image("Goose")
    }
}

/// The image that gets shared, 9:16 like an Instagram story: logo, the food, the place,
/// who's going, and the goose in its outfit. Fixed colors so it looks the same in dark mode.
struct StoryCard: View {
    let place: Restaurant
    let people: [Participant]
    let outfit: Outfit

    private let ink = Color(red: 0x3A / 255, green: 0x2A / 255, blue: 0x20 / 255)

    var body: some View {
        VStack(spacing: 10) {
            LogoText(size: 40)
                .padding(.top, 36)
            Spacer()
            if case .placeholder(let symbol, _) = place.photos.first {
                Text(symbol).font(.system(size: 90))
            } else {
                PlacePhotoView(photo: place.photos.first)
                    .frame(width: 200, height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
            }
            Text("we're eating at").font(.system(size: 20))
            Text(place.name)
                .font(.system(size: 40, weight: .heavy))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
            Text("\(String(format: "%.1f", place.rating)) ★ · \(place.cuisine.rawValue) · \(place.priceText)")
                .font(.system(size: 16))
            AvatarStack(people: people, size: 40)
                .padding(.top, 6)
            Spacer()
            HStack(alignment: .bottom) {
                Text("picked with GoosePick").font(.system(size: 15, weight: .bold))
                Spacer()
                DressedGoose(outfit: outfit, size: 96)
            }
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
        .frame(width: 360, height: 640)
        .background(Color(hex: 0xFFE0C3))
    }
}

/// Swipe up on the reveal: places most of the group liked, ranked. Plus "save this group?".
private struct BackupsSheet: View {
    @Environment(AppModel.self) private var model
    let session: PickSession
    let reveal: PickSession.Reveal
    @State private var groupName = ""
    @State private var saved = false
    @State private var detailsFor: Restaurant?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !reveal.backups.isEmpty {
                    Text("backups").gpText(.title).foregroundStyle(Theme.Colors.crayon)
                    ForEach(reveal.backups) { ranked in
                        Button { detailsFor = ranked.restaurant } label: {
                        HStack(spacing: 12) {
                            PlacePhotoView(photo: ranked.restaurant.photos.first)
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ranked.restaurant.name).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                                Text(PickResolver.likeLine(for: ranked, voters: reveal.voters, showNames: session.settings.showWhoLiked))
                                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Theme.Colors.deepBeak)
                        }
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("save this group?").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                    if saved {
                        Text("saved. it'll show up first next time.")
                            .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    } else {
                        HStack {
                            TextField("roommates, lunch crew...", text: $groupName)
                                .gpText(.body)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.Colors.feather))
                            Button("save") {
                                let people = session.participants.filter { !$0.left }.map(\.friend)
                                Task {
                                    await model.saveGroup(name: groupName, people: people)
                                    saved = true
                                }
                            }
                            .gpText(.bodyBold)
                            .foregroundStyle(Theme.Colors.deepBeak)
                            .disabled(groupName.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
                .padding(.top, 16)
            }
            .padding(Theme.Layout.screenPadding)
        }
        .background(Theme.Colors.cream)
        .sheet(item: $detailsFor) { place in
            PlaceDetailsSheet(place: place)
        }
    }
}

// MARK: - Tie: the host chooses how to break it

struct TieView: View {
    let session: PickSession
    @State private var goosePick: RankedPlace?

    var body: some View {
        if let winner = goosePick {
            DuckDuckGooseFlash(places: session.tied.map(\.restaurant), winner: winner.restaurant) {
                session.finishGoosePick(winner)
            }
        } else {
            VStack(spacing: 22) {
                Spacer()
                GooseView(size: 110)
                Text("it's a tie")
                    .gpText(.bigMoment)
                    .foregroundStyle(Theme.Colors.crayon)
                Text(session.tied.map(\.restaurant.name).joined(separator: " vs "))
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .multilineTextAlignment(.center)
                Spacer()
                // Guess: the host makes this choice, so the group doesn't vote on how to vote.
                Button("goose picks") {
                    Haptics.light()
                    goosePick = session.goosePicks()
                }
                .buttonStyle(.beak)
                Button("rematch") {
                    Haptics.light()
                    Task { await session.startRematch() }
                }
                .buttonStyle(.outline)
            }
            .padding(Theme.Layout.screenPadding)
            .background(Theme.Colors.cream.ignoresSafeArea())
        }
    }
}

/// Quick head to head between the top 2. Majority wins.
struct RematchView: View {
    let session: PickSession

    var body: some View {
        VStack(spacing: 12) {
            Text(session.myRematchChoice == nil ? "rematch. tap one." : "waiting on the others...")
                .gpText(.title)
                .foregroundStyle(Theme.Colors.crayon)
                .padding(.top, 16)
            ForEach(session.rematchPlaces) { place in
                Button {
                    Haptics.light()
                    Task { await session.chooseInRematch(place) }
                } label: {
                    ZStack(alignment: .bottomLeading) {
                        PlacePhotoView(photo: place.photos.first)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(place.name).gpText(.title).foregroundStyle(Theme.Colors.onPhoto)
                            Text(place.infoLine).gpText(.small).foregroundStyle(Theme.Colors.onPhoto.opacity(0.85))
                        }
                        .photoPanel()
                        .padding(12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Layout.cardRadius)
                            .strokeBorder(Theme.Colors.beak, lineWidth: session.myRematchChoice == place.id ? 4 : 0)
                    )
                    .opacity(session.myRematchChoice != nil && session.myRematchChoice != place.id ? 0.5 : 1)
                }
                .buttonStyle(.plain)
                .disabled(session.myRematchChoice != nil)
            }
        }
        .padding(Theme.Layout.screenPadding)
    }
}

// MARK: - Nobody liked anything

struct NoMatchView: View {
    let session: PickSession
    let close: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            HStack { CloseButton(action: close); Spacer() }
            Spacer()
            GooseView(size: 110)
            Text("tough crowd.")
                .gpText(.bigMoment)
                .foregroundStyle(Theme.Colors.crayon)
            Text("nobody agreed. honk.")
                .gpText(.body)
                .foregroundStyle(Theme.Colors.hatGray)
            Spacer()
            Button("deal a new deck") {
                Haptics.light()
                Task { await session.dealNewDeck() }
            }
            .buttonStyle(.beak)
            Button("widen the search") {
                Haptics.light()
                Task { await session.widenSearch() }
            }
            .buttonStyle(.outline)
        }
        .padding(Theme.Layout.screenPadding)
    }
}
