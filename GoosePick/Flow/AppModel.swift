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
        session.onResult = { [weak self] past in
            self?.history.insert(past, at: 0)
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
