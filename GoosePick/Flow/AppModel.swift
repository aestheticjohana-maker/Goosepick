import Foundation
import Observation

/// App-wide state: which backend and data source to use, saved groups,
/// history, and the pick that's open right now.
@MainActor
@Observable
final class AppModel {

    let backend: PickBackend
    let provider: RestaurantProvider

    var history: [PastPick] = []
    var groups: [SavedGroup] = []
    var friends: [Friend] = []
    var activeSession: PickSession?
    var showingStartPick = false
    /// Speed pick reuses your last price setting.
    var lastPrice = 2

    /// Food calendar. Guess: kept in memory with sample snaps until the backend stores them.
    var snaps: [FoodSnap] = SampleSnaps.make()

    // MARK: Coming-back features (sample data until the backend tracks them)

    /// Stickers you've earned. Guess: starts with three so the closet has something unlocked.
    var earnedStickers: Set<String> = ["first", "streak", "snap"]
    /// The sticker that was just earned, for the little banner on home.
    var newSticker: Sticker?
    /// What the goose is wearing, everywhere in the app.
    var outfit: Outfit = Outfit(rawValue: UserDefaults.standard.string(forKey: "outfit") ?? "") ?? .none {
        didSet { UserDefaults.standard.set(outfit.rawValue, forKey: "outfit") }
    }
    /// Your own ranked list of places, best first (restaurant names).
    var topSpots: [String] = ["Seoul Bowl", "Boba & Bao", "Slice Society", "Crust Fund", "Halal Cart Co."]
    /// The last pick we haven't asked "did you go?" about.
    var pendingVisit: PendingVisit? = PendingVisit(placeName: "Pho Real", with: "roommates")
    /// Weeks in a row each saved group has eaten together, by group id.
    var streaks: [String: Int] = ["g-roomies": 4, "g-lunch": 2]
    var feed: [FeedItem] = FeedItem.samples
    /// The goose cheers once per launch.
    var cheered = false

    var wrapped: WrappedStats {
        WrappedStats(picks: 41 + history.count, topSpot: topSpots.first ?? "Seoul Bowl")
    }

    var bestStreak: Int { streaks.values.max() ?? 0 }

    /// "4 weeks with roommates!" for the home goose, if any group has a streak going.
    var cheerLine: String? {
        guard let best = streaks.max(by: { $0.value < $1.value }), best.value > 1,
              let group = groups.first(where: { $0.id == best.key }) else { return nil }
        return "\(best.value) weeks with \(group.name)!"
    }

    func earn(_ id: String) {
        guard !earnedStickers.contains(id) else { return }
        earnedStickers.insert(id)
        newSticker = Sticker.named(id)
    }

    func isUnlocked(_ outfit: Outfit) -> Bool { earnedStickers.count >= outfit.stickersNeeded }

    func restaurant(named name: String) -> Restaurant? {
        SampleRestaurants.all.first { $0.name == name }
    }

    /// "Yes, we went": start ranking it against your top list.
    func startRanking() -> RankSession? {
        guard let visit = pendingVisit else { return nil }
        pendingVisit = nil
        topSpots.removeAll { $0 == visit.placeName }
        var session = RankSession(placeName: visit.placeName, high: topSpots.count)
        if topSpots.isEmpty { finishRanking(&session) }
        return session
    }

    /// One "which was better?" answer. `newIsBetter` = the new place beat the one shown.
    func answer(_ session: inout RankSession, newIsBetter: Bool) {
        if newIsBetter { session.high = session.middle } else { session.low = session.middle + 1 }
        if session.low >= session.high { finishRanking(&session) }
    }

    private func finishRanking(_ session: inout RankSession) {
        topSpots.insert(session.placeName, at: min(session.low, topSpots.count))
        session.finalPosition = session.low + 1
        earn("rank")
    }

    /// nil = signed out, so the welcome screen shows.
    /// Guess: saved on the phone for now; the real backend will own sign-in.
    var account: Account? = AppModel.loadAccount() {
        didSet { AppModel.save(account) }
    }

    /// The light/dark switch. Starts by following the phone.
    var appearance: Appearance = Appearance(rawValue: UserDefaults.standard.string(forKey: "appearance") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: "appearance") }
    }

    init() {
        // Swap these two lines when the real server and Google Places are ready.
        backend = MockPickBackend()
        provider = SampleRestaurantProvider()
    }

    func load() async {
        friends = await backend.friends()
        groups = await backend.savedGroups()
    }

    func startPick(_ settings: PickSettings, with group: SavedGroup? = nil) {
        if !settings.isSpeedPick { lastPrice = settings.maxPrice }
        let session = PickSession(settings: settings, backend: backend, provider: provider,
                                  preselectedFriendIDs: group?.memberIDs ?? [])
        session.onResult = { [weak self, weak session] past in
            guard let self else { return }
            self.history.insert(past, at: 0)
            self.pendingVisit = PendingVisit(
                placeName: past.winner.name,
                with: past.people.filter { $0.id != self.backend.me.id }.prefix(3).map(\.firstName).joined(separator: ", ")
            )
            if session?.settings.isSpeedPick == true { self.earn("speed") }
            if Calendar.current.component(.hour, from: Date()) >= 22 { self.earn("night") }
        }
        activeSession = session
    }

    func startSpeedPick(with group: SavedGroup? = nil) {
        startPick(.speed(lastPrice: lastPrice), with: group)
    }

    func saveGroup(name: String, people: [Friend]) async {
        let ids = people.map(\.id).filter { $0 != backend.me.id }
        guard !ids.isEmpty else { return }
        _ = await backend.saveGroup(name: name, memberIDs: ids)
        groups = await backend.savedGroups()
    }

    func friend(_ id: String) -> Friend? { friends.first { $0.id == id } }

    // MARK: - Food calendar

    func addSnap(photo: Data?, what: String, place: String, with ids: [String], on day: Date) {
        // Keep the day they chose, with the current time of day.
        let cal = Calendar.current
        let now = cal.dateComponents([.hour, .minute], from: Date())
        let date = cal.date(bySettingHour: now.hour ?? 12, minute: now.minute ?? 0, second: 0, of: day) ?? day
        let match = SampleRestaurants.all.first { $0.name.lowercased() == place.lowercased() }
        let snap = FoodSnap(id: UUID().uuidString, date: date, authorID: backend.me.id, what: what, place: place,
                            withIDs: ids, photoData: photo,
                            placeholder: match?.photos.first ?? .placeholder(symbol: "🍽️", hue: 0.07))
        snaps.append(snap)
    }

    // MARK: - Account

    /// Mock sign-in: any 6-digit code works until the real backend sends codes.
    func verify(code: String) async -> Bool {
        try? await Task.sleep(nanoseconds: 400_000_000)
        return code.count == 6 && code.allSatisfy(\.isNumber)
    }

    func signUp(firstName: String, username: String, contact: String) {
        account = Account(firstName: firstName, username: username, contact: contact)
    }

    /// Guess: a returning user's profile would come from the server. The mock makes one up.
    func logIn(contact: String) {
        account = Account(firstName: "you", username: "you", contact: contact)
    }

    func logOut() {
        activeSession = nil
        showingStartPick = false
        account = nil
    }

    nonisolated private static func loadAccount() -> Account? {
        guard let data = UserDefaults.standard.data(forKey: "account") else { return nil }
        return try? JSONDecoder().decode(Account.self, from: data)
    }

    private static func save(_ account: Account?) {
        if let account, let data = try? JSONEncoder().encode(account) {
            UserDefaults.standard.set(data, forKey: "account")
        } else {
            UserDefaults.standard.removeObject(forKey: "account")
        }
    }
}
