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
}
