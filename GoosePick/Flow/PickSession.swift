import Foundation
import Observation

/// One pick, from inviting friends to the reveal. Screens read from this and
/// call its methods; it talks to the backend and the restaurant provider.
@MainActor
@Observable
final class PickSession: Identifiable {

    enum Phase: Equatable {
        case loading
        case inviting
        case swiping
        case waiting
        case tie
        case rematch
        case revealing
        case noMatch
        case failed(String)
    }

    struct Reveal: Equatable {
        var winner: RankedPlace
        var voters: Int
        var backups: [RankedPlace]
        /// The places that flash by in the duck, duck, goose moment.
        var flashPlaces: [Restaurant]
    }

    let id = UUID()
    private(set) var phase: Phase = .loading
    var settings: PickSettings

    private(set) var deck: [Restaurant] = []
    private(set) var index = 0
    private(set) var participants: [Participant] = []
    private(set) var friends: [Friend] = []
    private(set) var groups: [SavedGroup] = []
    private(set) var endsAt: Date?
    private(set) var reveal: Reveal?
    private(set) var tied: [RankedPlace] = []
    private(set) var tieVoters = 0
    private(set) var rematchPlaces: [Restaurant] = []
    private(set) var myRematchChoice: String?
    private(set) var isOffline = false

    /// Called once when a winner is revealed, so home can show it in history.
    @ObservationIgnored var onResult: ((PastPick) -> Void)?

    @ObservationIgnored private let backend: PickBackend
    @ObservationIgnored private let provider: RestaurantProvider
    @ObservationIgnored private var pickID: String?
    @ObservationIgnored private var votes: [String: [String: Vote]] = [:]
    @ObservationIgnored private var rematchVotes: [String: String] = [:]
    @ObservationIgnored private var undoStack: [String] = []
    @ObservationIgnored private var seenIDs: Set<String> = []
    @ObservationIgnored private var eventsTask: Task<Void, Never>?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var preselected: [String]

    init(settings: PickSettings, backend: PickBackend, provider: RestaurantProvider, preselectedFriendIDs: [String] = []) {
        self.settings = settings
        self.backend = backend
        self.provider = provider
        self.preselected = preselectedFriendIDs
    }

    // MARK: - Derived

    var me: Participant? { participants.first { $0.isMe } }
    var others: [Participant] { participants.filter { !$0.isMe && !$0.left } }
    var joinedOthers: [Participant] { others.filter(\.joined) }
    var invitedIDs: Set<String> { Set(others.map(\.id)) }
    var canStartSwiping: Bool { !joinedOthers.isEmpty }
    var currentCard: Restaurant? { index < deck.count ? deck[index] : nil }
    var nextCard: Restaurant? { index + 1 < deck.count ? deck[index + 1] : nil }
    var canUndo: Bool { !undoStack.isEmpty }
    var stillSwiping: [Participant] { participants.filter { $0.joined && !$0.finished && !$0.left } }

    /// "waiting on Maya and 2 others" / "waiting on 4 people"
    var waitingLine: String {
        let names = stillSwiping.filter { !$0.isMe }.map(\.friend.firstName)
        switch names.count {
        case 0: return "everyone's done"
        case 1: return "waiting on \(names[0])"
        case 2...3:
            let others = names.count - 1
            return "waiting on \(names[0]) and \(others) other\(others == 1 ? "" : "s")"
        default: return "waiting on \(names.count) people"
        }
    }

    // MARK: - Start

    func begin() async {
        phase = .loading
        friends = await backend.friends()
        groups = await backend.savedGroups()
        participants = [Participant(friend: backend.me, isMe: true, joined: true)]
        do {
            deck = try await provider.deck(for: settings, excluding: [])
        } catch RestaurantProviderError.nothingNearby {
            phase = .failed("slim pickings out here.")
            return
        } catch {
            phase = .failed("couldn't load spots nearby. try again?")
            return
        }
        seenIDs.formUnion(deck.map(\.id))
        let created = await backend.createPick(settings: settings, deck: deck)
        pickID = created.pickID
        listen(to: created.events)
        phase = .inviting
        for id in preselected { await setInvited(id, true) }
    }

    private func listen(to events: AsyncStream<PickEvent>) {
        eventsTask = Task { [weak self] in
            for await event in events {
                self?.handle(event)
            }
        }
    }

    // MARK: - Invite

    func toggleInvite(_ friend: Friend) async {
        await setInvited(friend.id, !invitedIDs.contains(friend.id))
    }

    func inviteGroup(_ group: SavedGroup) async {
        for id in group.memberIDs where !invitedIDs.contains(id) {
            await setInvited(id, true)
        }
    }

    private func setInvited(_ friendID: String, _ invited: Bool) async {
        guard phase == .inviting || phase == .loading, let pickID else { return }
        if invited {
            guard let friend = friends.first(where: { $0.id == friendID }) else { return }
            participants.append(Participant(friend: friend))
            await backend.invite(friendID, to: pickID)
        } else {
            participants.removeAll { $0.id == friendID }
            await backend.uninvite(friendID, from: pickID)
        }
    }

    func startSwiping() async {
        guard canStartSwiping, let pickID else { return }
        // The invite list locks: anyone who hasn't joined yet isn't in this pick.
        participants.removeAll { !$0.joined }
        let end = Date().addingTimeInterval(TimeInterval(settings.minutesToSwipe * 60))
        endsAt = end
        phase = .swiping
        await backend.startSwiping(pickID: pickID, endsAt: end)
        startTicking()
    }

    // MARK: - Swipe

    func swipe(_ vote: Vote) {
        guard phase == .swiping, let card = currentCard, let pickID else { return }
        votes[backend.me.id, default: [:]][card.id] = vote
        undoStack.append(card.id)
        index += 1
        updateMe { $0.swipedCount = self.index }
        Task { await backend.submit(vote: vote, restaurantID: card.id, pickID: pickID) }
        if index >= deck.count { finishMySwiping() }
    }

    /// One step back at a time.
    func undo() {
        guard phase == .swiping, let last = undoStack.popLast(), let pickID else { return }
        votes[backend.me.id]?[last] = nil
        index = max(0, index - 1)
        updateMe { $0.swipedCount = self.index }
        Task { await backend.undo(restaurantID: last, pickID: pickID) }
    }

    private func finishMySwiping() {
        updateMe { $0.finished = true }
        phase = .waiting
        if let pickID { Task { await backend.finishedSwiping(pickID: pickID) } }
        checkIfEveryoneIsDone()
    }

    func nudgeEveryone() async {
        guard let pickID else { return }
        let ids = stillSwiping.filter { !$0.isMe }.map(\.id)
        await backend.nudge(friendIDs: ids, pickID: pickID)
    }

    func leave() async {
        tickTask?.cancel()
        eventsTask?.cancel()
        if let pickID { await backend.leave(pickID: pickID) }
    }

    // MARK: - Events from other people

    private func handle(_ event: PickEvent) {
        switch event {
        case .joined(let id):
            update(id) { $0.joined = true }
            Haptics.soft()
        case .swiped(let id, let placeID, let vote):
            votes[id, default: [:]][placeID] = vote
            update(id) { $0.swipedCount += 1 }
        case .finished(let id):
            update(id) { $0.finished = true }
            checkIfEveryoneIsDone()
        case .left(let id):
            // Their swipes are removed so they don't sway a result they won't be at.
            votes[id] = nil
            update(id) { $0.left = true }
            checkIfEveryoneIsDone()
        case .rematchVote(let id, let placeID):
            rematchVotes[id] = placeID
            checkRematch()
        }
    }

    private func update(_ id: String, _ change: (inout Participant) -> Void) {
        guard let i = participants.firstIndex(where: { $0.id == id }) else { return }
        change(&participants[i])
    }

    private func updateMe(_ change: (inout Participant) -> Void) {
        update(backend.me.id, change)
    }

    // MARK: - Timer

    private func startTicking() {
        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard let self else { return }
                if let end = self.endsAt, Date() >= end, self.phase == .swiping || self.phase == .waiting {
                    // Time's up: reveal with whoever finished. Unswiped cards count as neither.
                    self.resolve()
                    return
                }
            }
        }
    }

    private func checkIfEveryoneIsDone() {
        guard phase == .waiting else { return }
        guard stillSwiping.isEmpty else { return }
        // Everyone finished early: skip the rest of the timer.
        tickTask?.cancel()
        Haptics.medium()
        Task { [weak self] in
            // A short pause while the avatars line up.
            try? await Task.sleep(nanoseconds: 900_000_000)
            self?.resolve()
        }
    }

    // MARK: - Result

    private func resolve() {
        guard phase == .swiping || phase == .waiting else { return }
        tickTask?.cancel()
        let people = participants.filter { !$0.left }.map(\.friend)
        switch PickResolver.resolve(deck: deck, votes: votes, people: people) {
        case .winner(let top, let voters, let backups):
            showReveal(winner: top, voters: voters, backups: backups)
        case .tie(let places, let voters):
            tied = places
            tieVoters = voters
            phase = .tie
        case .noMatch:
            Haptics.soft()
            phase = .noMatch
        }
    }

    private func showReveal(winner: RankedPlace, voters: Int, backups: [RankedPlace]) {
        let flash = (backups.prefix(3).map(\.restaurant) + [winner.restaurant])
        reveal = Reveal(winner: winner, voters: voters, backups: backups, flashPlaces: flash)
        phase = .revealing
        onResult?(PastPick(id: pickID ?? UUID().uuidString,
                           winner: winner.restaurant,
                           people: participants.filter { !$0.left }.map(\.friend),
                           date: Date()))
    }

    // MARK: - Ties (the host chooses how to break it)

    /// The goose plays duck, duck, goose over the tied places and lands on one.
    func goosePicks() -> RankedPlace? {
        tied.randomElement()
    }

    func finishGoosePick(_ winner: RankedPlace) {
        let backups = tied.filter { $0.id != winner.id }
        showReveal(winner: winner, voters: tieVoters, backups: backups)
    }

    /// Quick head to head between the top 2, majority wins.
    func startRematch() async {
        guard let pickID else { return }
        rematchPlaces = Array(tied.prefix(2).map(\.restaurant))
        rematchVotes = [:]
        myRematchChoice = nil
        phase = .rematch
        await backend.startRematch(pickID: pickID, between: rematchPlaces)
    }

    func chooseInRematch(_ place: Restaurant) async {
        guard phase == .rematch, myRematchChoice == nil, let pickID else { return }
        myRematchChoice = place.id
        rematchVotes[backend.me.id] = place.id
        await backend.submitRematch(restaurantID: place.id, pickID: pickID)
        checkRematch()
    }

    private func checkRematch() {
        guard phase == .rematch else { return }
        let voterIDs = participants.filter { !$0.left }.map(\.id)
        guard voterIDs.allSatisfy({ rematchVotes[$0] != nil }) else { return }
        let counts: [(place: Restaurant, votes: Int)] = rematchPlaces.map { place in
            (place, rematchVotes.values.filter { $0 == place.id }.count)
        }
        let best = counts.map { $0.votes }.max() ?? 0
        let winners = counts.filter { $0.votes == best }.map { $0.place }
        // Still tied after the rematch: the goose decides.
        guard let winner = winners.randomElement() else { return }
        let ranked = RankedPlace(restaurant: winner, yesCount: best, likers: [])
        let loser = tied.first { $0.id != winner.id }
        showReveal(winner: ranked, voters: voterIDs.count, backups: loser.map { [$0] } ?? [])
    }

    // MARK: - Nobody liked anything ("tough crowd")

    func dealNewDeck() async {
        await reloadDeck(widen: false)
    }

    func widenSearch() async {
        await reloadDeck(widen: true)
    }

    private func reloadDeck(widen: Bool) async {
        guard let pickID else { return }
        if widen {
            settings.distance = .anywhere
            settings.maxPrice = 4
            settings.cuisines = []
        }
        phase = .loading
        do {
            var newDeck = try await provider.deck(for: settings, excluding: seenIDs)
            if newDeck.isEmpty { newDeck = try await provider.deck(for: settings, excluding: []) }
            deck = newDeck
        } catch {
            // Ran out of unseen places: reuse what's nearby.
            deck = (try? await provider.deck(for: settings, excluding: [])) ?? deck
        }
        seenIDs.formUnion(deck.map(\.id))
        votes = [:]
        undoStack = []
        index = 0
        for i in participants.indices {
            participants[i].swipedCount = 0
            participants[i].finished = false
        }
        let end = Date().addingTimeInterval(TimeInterval(settings.minutesToSwipe * 60))
        endsAt = end
        phase = .swiping
        await backend.replaceDeck(deck, pickID: pickID, endsAt: end)
        startTicking()
    }

    func retryLoading() async {
        await begin()
    }
}
