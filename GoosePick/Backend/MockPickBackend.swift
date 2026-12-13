import Foundation

/// A pretend server that lives on the phone. Fake friends join, swipe and
/// finish on their own, so the whole pick flow can be tried by one person.
///
/// Guess: one fake friend is always "the slow one" so the waiting room and
/// nudge button get exercised. Nudging them speeds them up.
@MainActor
final class MockPickBackend: PickBackend {

    let me = Friend(id: "me", firstName: "you", username: "you")

    private let allFriends: [Friend] = [
        Friend(id: "f-maya", firstName: "Maya", username: "mayaeats"),
        Friend(id: "f-jake", firstName: "Jake", username: "jakeb"),
        Friend(id: "f-priya", firstName: "Priya", username: "priyap"),
        Friend(id: "f-leo", firstName: "Leo", username: "leo.k"),
        Friend(id: "f-sam", firstName: "Sam", username: "samwich"),
        Friend(id: "f-ava", firstName: "Ava", username: "ava_r"),
        Friend(id: "f-noah", firstName: "Noah", username: "noahhh"),
        Friend(id: "f-zoe", firstName: "Zoe", username: "zoe.z"),
    ]

    private var groups: [SavedGroup] = [
        SavedGroup(id: "g-roomies", name: "roommates", memberIDs: ["f-maya", "f-priya", "f-ava"]),
        SavedGroup(id: "g-lunch", name: "lunch crew", memberIDs: ["f-jake", "f-leo", "f-sam", "f-noah"]),
    ]

    /// Each fake friend's favorite cuisines, so votes aren't pure coin flips.
    private let tastes: [String: Set<Cuisine>] = [
        "f-maya": [.mexican, .asian, .dessert],
        "f-jake": [.fastFood, .pizza, .american],
        "f-priya": [.indian, .asian, .mediterranean],
        "f-leo": [.pizza, .italian, .mexican],
        "f-sam": [.american, .breakfast, .fastFood],
        "f-ava": [.dessert, .asian, .italian],
        "f-noah": [.mexican, .mediterranean, .pizza],
        "f-zoe": [.asian, .breakfast, .dessert],
    ]

    private struct MockPick {
        var deck: [Restaurant]
        var continuation: AsyncStream<PickEvent>.Continuation
        var invited: Set<String> = []
        var joined: Set<String> = []
        var nudged: Set<String> = []
        var slowFriendID: String?
        var crowdFavorites: Set<String> = []
        var tasks: [String: Task<Void, Never>] = [:]
    }

    private var picks: [String: MockPick] = [:]

    // MARK: Friends and groups

    func friends() async -> [Friend] { allFriends }

    func savedGroups() async -> [SavedGroup] { groups }

    func saveGroup(name: String, memberIDs: [String]) async -> SavedGroup {
        let group = SavedGroup(id: UUID().uuidString, name: name, memberIDs: memberIDs)
        groups.insert(group, at: 0)
        return group
    }

    // MARK: Picks

    func createPick(settings: PickSettings, deck: [Restaurant]) async -> (pickID: String, events: AsyncStream<PickEvent>) {
        let id = UUID().uuidString
        var continuation: AsyncStream<PickEvent>.Continuation!
        let stream = AsyncStream<PickEvent> { continuation = $0 }
        picks[id] = MockPick(deck: deck, continuation: continuation, crowdFavorites: Self.favorites(in: deck))
        return (id, stream)
    }

    func invite(_ friendID: String, to pickID: String) async {
        guard picks[pickID] != nil else { return }
        picks[pickID]?.invited.insert(friendID)
        picks[pickID]?.tasks[friendID] = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64.random(in: 700_000_000...2_800_000_000))
            guard !Task.isCancelled, let self else { return }
            self.picks[pickID]?.joined.insert(friendID)
            self.picks[pickID]?.continuation.yield(.joined(friendID: friendID))
        }
    }

    func uninvite(_ friendID: String, from pickID: String) async {
        picks[pickID]?.tasks[friendID]?.cancel()
        picks[pickID]?.invited.remove(friendID)
        picks[pickID]?.joined.remove(friendID)
    }

    func startSwiping(pickID: String, endsAt: Date) async {
        guard let pick = picks[pickID] else { return }
        // Anyone who hasn't joined yet is dropped: the invite list locks here.
        for id in pick.invited where !pick.joined.contains(id) {
            picks[pickID]?.tasks[id]?.cancel()
        }
        let joined = Array(pick.joined)
        picks[pickID]?.slowFriendID = joined.count >= 2 ? joined.randomElement() : nil
        for id in joined { startFakeSwiper(id, pickID: pickID) }
    }

    func submit(vote: Vote, restaurantID: String, pickID: String) async {}
    func undo(restaurantID: String, pickID: String) async {}
    func finishedSwiping(pickID: String) async {}

    func nudge(friendIDs: [String], pickID: String) async {
        for id in friendIDs { picks[pickID]?.nudged.insert(id) }
    }

    func leave(pickID: String) async {
        guard let pick = picks.removeValue(forKey: pickID) else { return }
        pick.tasks.values.forEach { $0.cancel() }
        pick.continuation.finish()
    }

    func startRematch(pickID: String, between places: [Restaurant]) async {
        guard let pick = picks[pickID] else { return }
        for id in pick.joined {
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64.random(in: 600_000_000...2_500_000_000))
                guard let self, let choice = self.rematchChoice(for: id, places: places) else { return }
                self.picks[pickID]?.continuation.yield(.rematchVote(friendID: id, restaurantID: choice.id))
            }
        }
    }

    func submitRematch(restaurantID: String, pickID: String) async {}

    func replaceDeck(_ deck: [Restaurant], pickID: String, endsAt: Date) async {
        guard let pick = picks[pickID] else { return }
        pick.tasks.values.forEach { $0.cancel() }
        picks[pickID]?.deck = deck
        picks[pickID]?.crowdFavorites = Self.favorites(in: deck)
        for id in pick.joined { startFakeSwiper(id, pickID: pickID) }
    }

    // MARK: Fake swiping

    private func startFakeSwiper(_ friendID: String, pickID: String) {
        picks[pickID]?.tasks[friendID] = Task { [weak self] in
            guard let deck = self?.picks[pickID]?.deck else { return }
            for place in deck {
                let isSlow = self?.picks[pickID]?.slowFriendID == friendID
                let nudged = self?.picks[pickID]?.nudged.contains(friendID) ?? false
                let delay: ClosedRange<UInt64> = (isSlow && !nudged)
                    ? 5_000_000_000...9_000_000_000
                    : 350_000_000...1_400_000_000
                try? await Task.sleep(nanoseconds: UInt64.random(in: delay))
                guard !Task.isCancelled, let self else { return }
                let vote = self.fakeVote(friendID, place: place, pickID: pickID)
                self.picks[pickID]?.continuation.yield(.swiped(friendID: friendID, restaurantID: place.id, vote: vote))
            }
            guard !Task.isCancelled, let self else { return }
            self.picks[pickID]?.continuation.yield(.finished(friendID: friendID))
        }
    }

    private func fakeVote(_ friendID: String, place: Restaurant, pickID: String) -> Vote {
        var chance = 0.22
        if tastes[friendID]?.contains(place.cuisine) == true { chance = 0.65 }
        if picks[pickID]?.crowdFavorites.contains(place.id) == true { chance = max(chance, 0.85) }
        return Double.random(in: 0...1) < chance ? .goose : .duck
    }

    private func rematchChoice(for friendID: String, places: [Restaurant]) -> Restaurant? {
        let liked = places.filter { tastes[friendID]?.contains($0.cuisine) == true }
        return liked.randomElement() ?? places.randomElement()
    }

    /// One or two places the fake group tends to agree on, so there's usually a winner.
    private static func favorites(in deck: [Restaurant]) -> Set<String> {
        Set(deck.shuffled().prefix(Int.random(in: 1...2)).map(\.id))
    }
}
