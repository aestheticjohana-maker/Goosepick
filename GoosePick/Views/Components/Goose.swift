import SwiftUI

/// Something the goose should react to, e.g. a swipe. Make a new one each time
/// (the id changes) so the same reaction can play twice in a row.
struct GooseReaction: Equatable {
    enum Kind { case honk, yum, meh }
    var kind: Kind
    var id = UUID()

    static func yum() -> GooseReaction { GooseReaction(kind: .yum) }
    static func meh() -> GooseReaction { GooseReaction(kind: .meh) }
}

/// The mascot, alive: it blinks and looks around on its own, hops and honks when
/// tapped, can stroll or pace, react to swipes, and dance at the reveal.
/// Reduce Motion turns the moving parts off (the goose still honks, just without hopping).
struct GooseView: View {
    enum Walk { case none, stroll, pace }

    var size: CGFloat = 80
    var walk: Walk = .none
    var dancing = false
    /// Speech bubble sits to the left instead of the right (for geese in a right corner).
    var bubbleOnLeft = false
    var reaction: GooseReaction? = nil
    var tappable = true
    /// Said once when the goose appears, e.g. "4 weeks with roommates!".
    var greeting: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Optional so a goose still draws where the app model isn't in the environment.
    @Environment(AppModel.self) private var model: AppModel?

    @State private var blinking = false
    @State private var lookingBack = false
    @State private var hop: CGFloat = 0
    @State private var squash: CGFloat = 1
    @State private var tilt: Double = 0
    @State private var bubble: String?
    @State private var walkX: CGFloat = 0
    @State private var facingLeft = false
    @State private var walking = false
    @State private var danceStep = 0

    private var side: CGFloat { max(size, Theme.Layout.minGooseSize) }

    var body: some View {
        TimelineView(.animation(paused: !walking || reduceMotion)) { timeline in
            // Waddle: a quick side-to-side rock while walking.
            let t = timeline.date.timeIntervalSinceReferenceDate
            let waddle = walking && !reduceMotion ? sin(t * 18) * 4 : 0

            goose
                .rotationEffect(.degrees(waddle + tilt + danceTilt), anchor: .bottom)
        }
        .scaleEffect(x: (facingLeft != lookingBack) ? -1 : 1, y: 1)
        .scaleEffect(x: 2 - squash, y: squash, anchor: .bottom)
        .offset(x: walkX, y: -hop - danceHop)
        .overlay(alignment: bubbleOnLeft ? .topLeading : .topTrailing) { speech }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
        .onTapGesture { if tappable { honk() } }
        .accessibilityElement()
        .accessibilityLabel("goose")
        .accessibilityAddTraits(tappable ? .isButton : [])
        .accessibilityHint(tappable ? "tap to honk" : "")
        .task { await idleLoop() }
        .task {
            guard let greeting else { return }
            try? await Task.sleep(nanoseconds: 700_000_000)
            honk()
            say(greeting, seconds: 2.6)
        }
        .task(id: walk) { await walkLoop() }
        .task(id: dancing) { await danceLoop() }
        .onChange(of: reaction) { _, new in
            guard let new else { return }
            switch new.kind {
            case .honk: honk()
            case .yum: react(say: ["yum!", "ooh", "me too"].randomElement()!, happy: true)
            case .meh: react(say: ["meh", "nah", "pass"].randomElement()!, happy: false)
            }
        }
    }

    // MARK: Drawing

    private var goose: some View {
        Image("Goose")
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            // Whatever the goose is wearing (profile > goose closet).
            .overlay { GooseOutfitView(outfit: model?.outfit ?? .none) }
            // Eyelid: a white lid over the eye with a little closed-eye line.
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .bottom) {
                    Ellipse().fill(Color.white)
                    Capsule().fill(Color(red: 0.15, green: 0.125, blue: 0.1))
                        .frame(height: max(1.5, side * 0.008))
                }
                .frame(width: side * 0.086, height: side * 0.08)
                .scaleEffect(x: 1, y: blinking ? 1 : 0.001, anchor: .top)
                .offset(x: side * 0.474, y: side * 0.144)
                .allowsHitTesting(false)
            }
    }

    @ViewBuilder private var speech: some View {
        if let bubble {
            Text(bubble)
                .font(.system(size: max(11, side * 0.11), weight: .heavy))
                .foregroundStyle(Theme.Colors.crayon)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(Theme.Colors.feather))
                .overlay(Capsule().strokeBorder(Theme.Colors.crayon, lineWidth: 2))
                .fixedSize()
                .offset(x: bubbleOnLeft ? -side * 0.25 : side * 0.2, y: -side * 0.12)
                .transition(.scale(scale: 0.5, anchor: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    private var danceTilt: Double { dancing && !reduceMotion ? [-10, 0, 10, 0][danceStep % 4] : 0 }
    private var danceHop: CGFloat { dancing && !reduceMotion && danceStep % 2 == 1 ? side * 0.14 : 0 }

    // MARK: Behaviors

    private func say(_ text: String, seconds: Double = 0.9) {
        withAnimation(Theme.Motion.bouncy) { bubble = text }
        Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            withAnimation(Theme.Motion.fade) { if bubble == text { bubble = nil } }
        }
    }

    private func honk() {
        Haptics.light()
        say(["honk!", "HONK", "honk honk", "hi!", "hungry?"].randomElement()!)
        guard !reduceMotion else { return }
        Task {
            withAnimation(.easeOut(duration: 0.1)) { squash = 0.88 }
            try? await Task.sleep(nanoseconds: 100_000_000)
            withAnimation(Theme.Motion.bouncy) { squash = 1.06; hop = side * 0.22; tilt = -6 }
            try? await Task.sleep(nanoseconds: 200_000_000)
            withAnimation(Theme.Motion.bouncy) { squash = 1; hop = 0; tilt = 0 }
        }
    }

    /// Happy: a hop. Not into it: a little head shake.
    private func react(say text: String, happy: Bool) {
        say(text)
        guard !reduceMotion else { return }
        Task {
            if happy {
                withAnimation(Theme.Motion.bouncy) { hop = side * 0.26; tilt = -8 }
                try? await Task.sleep(nanoseconds: 180_000_000)
                withAnimation(Theme.Motion.bouncy) { hop = 0; tilt = 0; squash = 0.92 }
                try? await Task.sleep(nanoseconds: 120_000_000)
                withAnimation(Theme.Motion.bouncy) { squash = 1 }
            } else {
                for angle in [-10.0, 10, -5, 0] {
                    withAnimation(.easeInOut(duration: 0.14)) { tilt = angle }
                    try? await Task.sleep(nanoseconds: 140_000_000)
                }
            }
        }
    }

    /// Blinks every few seconds, and now and then glances behind it.
    private func idleLoop() async {
        guard !reduceMotion else { return }
        var count = 0
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64.random(in: 2_500_000_000...5_000_000_000))
            if Task.isCancelled { return }
            withAnimation(.easeIn(duration: 0.06)) { blinking = true }
            try? await Task.sleep(nanoseconds: 130_000_000)
            withAnimation(.easeOut(duration: 0.08)) { blinking = false }
            count += 1
            if count % 3 == 0 && walk == .none && !dancing {
                try? await Task.sleep(nanoseconds: 400_000_000)
                lookingBack = true
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                lookingBack = false
            }
        }
    }

    /// Stroll: stands a while, wanders right, then left, then home. Pace: back and forth forever.
    private func walkLoop() async {
        walkX = 0; facingLeft = false; walking = false
        guard walk != .none, !reduceMotion else { return }
        let reach = side * (walk == .pace ? 0.5 : 0.55)
        func go(to x: CGFloat, seconds: Double) async {
            facingLeft = x < walkX
            walking = true
            withAnimation(.linear(duration: seconds)) { walkX = x }
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            walking = false
        }
        while !Task.isCancelled {
            if walk == .stroll {
                try? await Task.sleep(nanoseconds: 7_000_000_000)
                if Task.isCancelled { return }
                await go(to: reach, seconds: 1.6)
                await go(to: -reach, seconds: 2.6)
                await go(to: 0, seconds: 1.3)
                facingLeft = false
            } else {
                await go(to: reach, seconds: 3.2)
                await go(to: -reach, seconds: 3.2)
            }
        }
    }

    private func danceLoop() async {
        danceStep = 0
        guard dancing, !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 230_000_000)
            withAnimation(.easeInOut(duration: 0.22)) { danceStep += 1 }
        }
    }
}
