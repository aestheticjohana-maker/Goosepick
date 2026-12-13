import Foundation

/// Things that happen in a pick that come from other people's phones.
enum PickEvent {
    case joined(friendID: String)
    case swiped(friendID: String, restaurantID: String, vote: Vote)
    case finished(friendID: String)
    case left(friendID: String)
    /// A rematch vote between the top 2.
    case rematchVote(friendID: String, restaurantID: String)
}

/// Everything the app needs from a server: accounts, friends, saved groups and live picks.
///
/// Today the app runs on `MockPickBackend`, which fakes friends on this phone.
/// The plan is Supabase (free tier: sign-in by email or phone, a Postgres
/// database, and realtime updates). See `SupabaseBackend.swift` and
/// `docs/supabase-schema.sql`. Once the keys exist, a `SupabasePickBackend`
/// conforms to this protocol and gets swapped in `AppModel`.
@MainActor
protocol PickBackend: AnyObject {
    var me: Friend { get }

    func friends() async -> [Friend]
    func savedGroups() async -> [SavedGroup]
    func saveGroup(name: String, memberIDs: [String]) async -> SavedGroup

    /// Create a pick and get a stream of what other people do in it.
    func createPick(settings: PickSettings, deck: [Restaurant]) async -> (pickID: String, events: AsyncStream<PickEvent>)
    func invite(_ friendID: String, to pickID: String) async
    func uninvite(_ friendID: String, from pickID: String) async
    /// Host taps "start swiping". Locks the invite list and starts the timer for everyone.
    func startSwiping(pickID: String, endsAt: Date) async
    func submit(vote: Vote, restaurantID: String, pickID: String) async
    func undo(restaurantID: String, pickID: String) async
    func finishedSwiping(pickID: String) async
    func nudge(friendIDs: [String], pickID: String) async
    func leave(pickID: String) async
    func startRematch(pickID: String, between: [Restaurant]) async
    func submitRematch(restaurantID: String, pickID: String) async
    /// A new deck for the same group (after "tough crowd").
    func replaceDeck(_ deck: [Restaurant], pickID: String, endsAt: Date) async
}
