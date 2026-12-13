import SwiftUI

/// "waiting on Maya and 2 others". The only screen where the goose moves on its own.
struct WaitingRoomView: View {
    let session: PickSession
    let leave: () -> Void
    @State private var nudged = false

    var body: some View {
        let everyoneDone = session.stillSwiping.isEmpty

        VStack(spacing: 24) {
            HStack {
                Spacer()
                Menu {
                    Button("leave pick", role: .destructive, action: leave)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.Colors.crayon)
                        .frame(width: 40, height: 40)
                }
                .accessibilityLabel("more")
            }

            Spacer()

            GooseView(size: 140, walk: .pace)

            VStack(spacing: 10) {
                Text(session.waitingLine)
                    .gpText(.title)
                    .foregroundStyle(Theme.Colors.crayon)
                    .multilineTextAlignment(.center)
                if !everyoneDone {
                    CountdownText(endsAt: session.endsAt)
                }
            }

            // Everyone's faces with rings that fill as they go. Done people line up.
            AvatarStack(people: session.participants.filter { $0.joined && !$0.left },
                        size: 40, showProgress: true, deckSize: session.deck.count)
                .animation(Theme.Motion.spring, value: everyoneDone)

            Spacer()

            if !everyoneDone {
                Button(nudged ? "nudged" : "nudge everyone") {
                    Haptics.light()
                    nudged = true
                    Task { await session.nudgeEveryone() }
                }
                .buttonStyle(.outline)
                .disabled(nudged)
                .opacity(nudged ? 0.5 : 1)
            }
        }
        .padding(Theme.Layout.screenPadding)
        .background(Theme.Colors.mint.ignoresSafeArea())
    }
}

