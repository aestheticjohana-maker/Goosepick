import SwiftUI

/// Everything inside a pick. Shows the right screen for where the pick is.
struct PickFlowView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let session: PickSession

    var body: some View {
        ZStack {
            Theme.Colors.feather.ignoresSafeArea()

            switch session.phase {
            case .loading:
                LoadingDeckView(close: close)
            case .inviting:
                InviteView(session: session, close: close)
            case .swiping:
                SwipeView(session: session, leave: leave)
            case .waiting:
                WaitingRoomView(session: session, leave: leave)
            case .tie:
                TieView(session: session)
            case .rematch:
                RematchView(session: session)
            case .revealing:
                if let reveal = session.reveal {
                    RevealView(session: session, reveal: reveal, close: close)
                }
            case .noMatch:
                NoMatchView(session: session, close: close)
            case .failed(let message):
                FailedView(message: message, retry: { Task { await session.retryLoading() } }, close: close)
            }

            if session.isOffline {
                VStack {
                    Text("offline, we'll catch up.")
                        .gpText(.small)
                        .foregroundStyle(Theme.Colors.crayon)
                        .frame(maxWidth: .infinity)
                        .padding(6)
                        .background(Theme.Colors.cream)
                    Spacer()
                }
            }
        }
        .animation(reduceMotion ? Theme.Motion.fade : Theme.Motion.spring, value: session.phase)
        .task { await session.begin() }
    }

    private func close() {
        Task {
            await session.leave()
            model.activeSession = nil
        }
    }

    private func leave() {
        close()
    }
}

/// While the deck loads: a gray card-shaped block with a shimmer. No spinner.
private struct LoadingDeckView: View {
    let close: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                CloseButton(action: close)
                Spacer()
            }
            ShimmerBlock()
                .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius))
            Text("finding spots...")
                .gpText(.small)
                .foregroundStyle(Theme.Colors.hatGray)
        }
        .padding(Theme.Layout.screenPadding)
    }
}

private struct FailedView: View {
    let message: String
    let retry: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            HStack { CloseButton(action: close); Spacer() }
            Spacer()
            GooseView(size: 96)
            Text(message)
                .gpText(.title)
                .foregroundStyle(Theme.Colors.crayon)
                .multilineTextAlignment(.center)
            Spacer()
            Button("try again", action: retry).buttonStyle(.beak)
        }
        .padding(Theme.Layout.screenPadding)
    }
}

struct CloseButton: View {
    var onPhoto = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(onPhoto ? Theme.Colors.onPhoto : Theme.Colors.crayon)
                .frame(width: 40, height: 40)
                .background(Circle().fill(onPhoto ? Color.black.opacity(0.3) : Theme.Colors.cream))
        }
        .accessibilityLabel("close")
    }
}
