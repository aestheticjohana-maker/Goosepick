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
                groupCards
                recentPicks
                GooseView(size: 80)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.bottom, 110)   // room for the tab bar
        }
        .background {
            Theme.Colors.feather.ignoresSafeArea()
        }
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
        // The top of home is a flat light grey block with rounded bottom corners.
        .background(alignment: .bottom) {
            UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28)
                .fill(Theme.Colors.mist)
                .padding(.horizontal, -Theme.Layout.screenPadding)
                .padding(.top, -600)   // reaches up under the status bar and overscroll
        }
    }

    // MARK: Saved groups

    /// Saved groups as big tappable cards, two per row. Tap one to start a pick with them.
    private var groupCards: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("your groups").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(Array(model.groups.enumerated()), id: \.element.id) { index, group in
                    let members = group.memberIDs.compactMap { model.friend($0) }
                    Button {
                        Haptics.light()
                        model.startPick(PickSettings(maxPrice: model.lastPrice), with: group)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            AvatarStack(people: members.map { Participant(friend: $0) }, size: 40)
                            Spacer(minLength: 0)
                            Text(group.name)
                                .gpText(.bodyBold)
                                .foregroundStyle(Theme.Colors.crayon)
                            Text(members.map(\.firstName).joined(separator: ", "))
                                .gpText(.small)
                                .foregroundStyle(Theme.Colors.hatGray)
                                .lineLimit(1)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: 150, maxHeight: 150, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 22)
                                .fill(index.isMultiple(of: 2) ? Theme.Colors.skyPastel : Theme.Colors.creamsicle)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("start a pick with \(group.name)")
                }
            }
            Button {
                Haptics.light()
                model.showingStartPick = true
            } label: {
                Text("+ new group")
                    .gpText(.bodyBold)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(Theme.Colors.hatLight, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: History

    private var recentPicks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("recent picks").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
            if model.history.isEmpty {
                Text("your picks will show up here.")
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Layout.rowRadius)
                            .strokeBorder(Theme.Colors.hatLight, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(model.history.prefix(3).enumerated()), id: \.element.id) { index, pick in
                        if index > 0 { Divider().overlay(Theme.Colors.hatLight) }
                        HistoryRow(pick: pick) { detailsFor = pick.winner }
                            .padding(.vertical, 10)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius).fill(Theme.Colors.mist))
            }
        }
    }
}

// MARK: - Pieces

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
