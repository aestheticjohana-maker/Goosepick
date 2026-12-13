import Foundation

/// A place and how many people said goose to it.
struct RankedPlace: Identifiable, Hashable {
    var restaurant: Restaurant
    var yesCount: Int
    /// First names of everyone who liked it (only shown if the pick has "show who liked" on).
    var likers: [String]
    var id: String { restaurant.id }
}

enum PickOutcome: Hashable {
    /// The place with the most goose votes. `backups` are the rest, ranked.
    case winner(RankedPlace, voters: Int, backups: [RankedPlace])
    /// Two or more places share the top score.
    case tie([RankedPlace], voters: Int)
    /// Nobody liked anything.
    case noMatch
}

/// Decides the result of a pick. Pure logic, no UI, so it's easy to test.
///
/// Rules from the brief:
/// - Most goose (yes) votes wins, whatever the group size.
/// - Cards someone never got to count as neither yes nor no.
/// - People who left the pick don't count at all.
enum PickResolver {

    /// - Parameters:
    ///   - deck: the places in the pick.
    ///   - votes: person id -> (restaurant id -> vote).
    ///   - people: everyone still in the pick (not people who left).
    static func resolve(deck: [Restaurant], votes: [String: [String: Vote]], people: [Friend]) -> PickOutcome {
        let peopleIDs = Set(people.map(\.id))
        let names = Dictionary(uniqueKeysWithValues: people.map { ($0.id, $0.firstName) })
        // Only people who swiped at least once count as voters.
        let voters = votes.filter { peopleIDs.contains($0.key) && !$0.value.isEmpty }

        let ranked: [RankedPlace] = deck.map { place in
            let likers = voters.compactMap { personID, theirVotes in
                theirVotes[place.id] == .goose ? names[personID] : nil
            }.sorted()
            return RankedPlace(restaurant: place, yesCount: likers.count, likers: likers)
        }
        .filter { $0.yesCount > 0 }
        .sorted { a, b in
            if a.yesCount != b.yesCount { return a.yesCount > b.yesCount }
            return a.restaurant.rating > b.restaurant.rating   // only for ordering backups
        }

        guard let top = ranked.first else { return .noMatch }
        let tied = ranked.filter { $0.yesCount == top.yesCount }
        if tied.count > 1 {
            return .tie(tied, voters: voters.count)
        }
        return .winner(top, voters: voters.count, backups: Array(ranked.dropFirst()))
    }

    /// "everyone's down for" vs "9 of 12 picked". Same size, so a most-votes win never feels like second place.
    static func headline(yes: Int, of voters: Int) -> String {
        if voters <= 1 { return "you're down for" }
        return yes >= voters ? "everyone's down for" : "\(yes) of \(voters) picked"
    }

    /// "Maya, Jake and 2 others" (names on) or "4 of 5 liked this" (anonymous).
    static func likeLine(for place: RankedPlace, voters: Int, showNames: Bool) -> String {
        guard showNames, !place.likers.isEmpty else {
            return "\(place.yesCount) of \(voters) liked this"
        }
        let names = place.likers
        switch names.count {
        case 1: return "\(names[0]) liked this"
        case 2: return "\(names[0]) and \(names[1])"
        default:
            let others = names.count - 2
            return "\(names[0]), \(names[1]) and \(others) other\(others == 1 ? "" : "s")"
        }
    }
}
