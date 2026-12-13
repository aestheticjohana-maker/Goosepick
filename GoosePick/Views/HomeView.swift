import SwiftUI

/// Home: one main thing (start a pick), plus a little personality.
/// The "pick" tab. Lives inside MainTabsView next to the food calendar.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var showingProfile = false
    @State private var detailsFor: Restaurant?

    var body: some View {
        @Bindable var model = model

        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                if !model.groups.isEmpty { groupBubbles }
                if let last = model.history.first { GoAgainCard(pick: last) }
                recentPicks
                TappableGoose()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.bottom, 110)   // room for the tab bar
        }
        .background(Theme.Colors.feather)
        .sheet(item: $detailsFor) { place in
            PlaceDetailsSheet(place: place)
        }
        .sheet(isPresented: $showingProfile) {
            ProfileSheet()
        }
        .sheet(isPresented: $model.showingStartPick) {
            StartPickView()
        }
        .fullScreenCover(item: $model.activeSession) { session in
            PickFlowView(session: session)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ThemeToggle()
                Spacer()
                Button {
                    Haptics.light()
                    showingProfile = true
                } label: {
                    AvatarView(friend: model.account?.asFriend, size: Theme.Layout.avatarSize)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("your profile")
            }
            if let meal = MealTime.current {
                Text("\(meal) time?")
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.hatGray)
            }
            Text("where are we eating?")
                .gpText(.bigMoment)
                .foregroundStyle(Theme.Colors.crayon)

            HStack(spacing: Theme.Layout.gap) {
                Button("start a pick") {
                    Haptics.light()
                    model.showingStartPick = true
                }
                .buttonStyle(.beak)

                Button("speed pick") {
                    Haptics.light()
                    model.startSpeedPick()
                }
                .buttonStyle(.outline)
                .frame(width: 130)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 26)
        // The top of home is a flat Creamsicle block with rounded bottom corners.
        .background(alignment: .bottom) {
            UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28)
                .fill(Theme.Colors.creamsicle)
                .padding(.horizontal, -Theme.Layout.screenPadding)
                .padding(.top, -600)   // reaches up under the status bar and overscroll
        }
    }

    // MARK: Saved groups

    private var groupBubbles: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("your groups").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(model.groups) { group in
                        Button {
                            Haptics.light()
                            model.startPick(PickSettings(maxPrice: model.lastPrice), with: group)
                        } label: {
                            VStack(spacing: 8) {
                                AvatarStack(people: group.memberIDs.compactMap { id in
                                    model.friend(id).map { Participant(friend: $0) }
                                }, size: 34)
                                Text(group.name)
                                    .gpText(.small)
                                    .foregroundStyle(Theme.Colors.crayon)
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("start a pick with \(group.name)")
                    }
                }
            }
        }
    }

    // MARK: History

    private var recentPicks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("recent picks").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            if model.history.isEmpty {
                Text("your picks will show up here.")
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
            } else {
                ForEach(model.history.prefix(3)) { pick in
                    HistoryRow(pick: pick) { detailsFor = pick.winner }
                }
            }
        }
    }
}

// MARK: - Pieces

private struct GoAgainCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let pick: PastPick

    var body: some View {
        HStack(spacing: 14) {
            PlacePhotoView(photo: pick.winner.photos.first)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(pick.winner.name).gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                Text(pick.date, format: .relative(presentation: .named))
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            }
            Spacer()
            Button("go again") {
                if let url = Links.maps(for: pick.winner) { openURL(url) }
            }
            .gpText(.bodyBold)
            .foregroundStyle(Theme.Colors.deepBeak)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius).fill(Theme.Colors.cream))
    }
}

private struct HistoryRow: View {
    let pick: PastPick
    /// Opens what the place sells.
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                PlacePhotoView(photo: pick.winner.photos.first)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text(pick.winner.name).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                    Text(pick.people.filter { $0.id != "me" }.map(\.firstName).joined(separator: ", "))
                        .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                        .lineLimit(1)
                }
                Spacer()
                Text(pick.date, format: .dateTime.month(.abbreviated).day())
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            }
        }
        .buttonStyle(.plain)
    }
}

/// Tap it and it waddles. Pure fun, nothing important hidden behind it.
private struct TappableGoose: View {
    @State private var waddle = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GooseView(size: 72)
            .rotationEffect(.degrees(reduceMotion ? 0 : (waddle % 2 == 0 ? 0 : -8)))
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
            .accessibilityHidden(true)
    }
}

/// Around usual mealtimes, home asks "lunch time?".
enum MealTime {
    static var current: String? {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 7...9: return "breakfast"
        case 11...13: return "lunch"
        case 17...20: return "dinner"
        case 22...23, 0...1: return "late night snack"
        default: return nil
        }
    }
}
