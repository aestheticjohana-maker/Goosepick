import SwiftUI

/// "who's eating?" Circles fill in with friends' faces as they join.
struct InviteView: View {
    let session: PickSession
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CloseButton(action: close)
                Spacer()
                Text(session.settings.isSpeedPick ? "speed pick · \(session.settings.minutesToSwipe) min" : session.settings.location.label)
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.hatGray)
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.top, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    Text("who's eating?")
                        .gpText(.bigMoment)
                        .foregroundStyle(Theme.Colors.crayon)
                        .padding(.top, 12)

                    JoinCircles(session: session)

                    if !session.groups.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("groups").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                            FlowLayout(spacing: 8) {
                                ForEach(session.groups) { group in
                                    let allIn = group.memberIDs.allSatisfy { session.invitedIDs.contains($0) }
                                    Chip(label: group.name, selected: allIn) {
                                        Task { await session.inviteGroup(group) }
                                    }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("friends").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                        ForEach(session.friends) { friend in
                            FriendRow(friend: friend, state: state(of: friend)) {
                                Task { await session.toggleInvite(friend) }
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Layout.screenPadding)
                .padding(.bottom, 24)
            }

            VStack(spacing: 8) {
                Button("start swiping") {
                    Haptics.light()
                    Task { await session.startSwiping() }
                }
                .buttonStyle(.beak)
                .disabled(!session.canStartSwiping)

                Text(session.canStartSwiping
                     ? "the \(session.settings.minutesToSwipe) min timer starts when you tap"
                     : "unlocks once a friend joins")
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.hatGray)
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.vertical, 12)
        }
    }

    private func state(of friend: Friend) -> FriendRow.RowState {
        guard let p = session.others.first(where: { $0.id == friend.id }) else { return .notInvited }
        return p.joined ? .joined : .invited
    }
}

/// The fun part: empty circles that pop full as friends join.
private struct JoinCircles: View {
    let session: PickSession
    private let slots = Theme.Layout.maxVisibleAvatars

    var body: some View {
        let joined = session.joinedOthers
        let waiting = session.others.count - joined.count
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ForEach(0..<slots, id: \.self) { i in
                    if joined.count > slots && i == slots - 1 {
                        Text("+\(joined.count - (slots - 1))")
                            .gpText(.bodyBold)
                            .foregroundStyle(Theme.Colors.crayon)
                            .frame(width: 56, height: 56)
                            .background(Circle().fill(Theme.Colors.cream))
                    } else {
                        AvatarView(friend: i < joined.count ? joined[i].friend : nil, size: 56)
                            .scaleEffect(i < joined.count ? 1 : 0.92)
                            .animation(Theme.Motion.bouncy, value: joined.count)
                    }
                }
            }
            Text(joinedLine(joined: joined.count, waiting: waiting))
                .tabular()
                .gpText(.small)
                .foregroundStyle(Theme.Colors.hatGray)
        }
    }

    private func joinedLine(joined: Int, waiting: Int) -> String {
        if joined == 0 && waiting == 0 { return "invite friends below. they get a push to join." }
        let inText = joined > slots ? "\(joined + 1) people in" : "\(joined) joined"
        return waiting > 0 ? "\(inText) · \(waiting) on the way" : inText
    }
}

private struct FriendRow: View {
    enum RowState { case notInvited, invited, joined }
    let friend: Friend
    let state: RowState
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.light(); action() }) {
            HStack(spacing: 12) {
                AvatarView(friend: friend, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(friend.firstName).gpText(.body).foregroundStyle(Theme.Colors.crayon)
                    Text("@\(friend.username)").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                }
                Spacer()
                switch state {
                case .notInvited:
                    Text("invite").gpText(.bodyBold).foregroundStyle(Theme.Colors.deepBeak)
                case .invited:
                    Text("invited").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                case .joined:
                    Label("in", systemImage: "checkmark")
                        .gpText(.small)
                        .foregroundStyle(Theme.Colors.crayon)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Theme.Colors.creamsicle))
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(state == .joined)
    }
}
