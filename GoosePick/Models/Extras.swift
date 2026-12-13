import SwiftUI

// MARK: - Stickers (badges)

/// A goose sticker you earn by using the app. Shown on your profile; enough of them unlock outfits.
struct Sticker: Identifiable, Hashable {
    let id: String
    let icon: String
    let name: String
    /// How to earn it. Shown under a locked sticker.
    let how: String
    let fill: Color

    static let all: [Sticker] = [
        Sticker(id: "first", icon: "🥚", name: "first pick", how: "finish your first pick", fill: Theme.Colors.butter),
        Sticker(id: "streak", icon: "🔥", name: "4 week streak", how: "eat with a group 4 weeks in a row", fill: Theme.Colors.creamsicle),
        Sticker(id: "snap", icon: "📸", name: "food diary", how: "snap 5 meals on your calendar", fill: Theme.Colors.skyPastel),
        Sticker(id: "speed", icon: "⚡", name: "speed demon", how: "finish a speed pick", fill: Theme.Colors.butter),
        Sticker(id: "rank", icon: "⭐", name: "taste maker", how: "rank a spot on your top list", fill: Theme.Colors.mint),
        Sticker(id: "wrapped", icon: "🎁", name: "wrapped 2026", how: "open your 2026 wrapped", fill: Theme.Colors.blush),
        Sticker(id: "explorer", icon: "🧭", name: "explorer", how: "try 10 new spots (7 of 10)", fill: Theme.Colors.mint),
        Sticker(id: "night", icon: "🌙", name: "night owl", how: "pick after 10pm", fill: Theme.Colors.lavender),
    ]

    static func named(_ id: String) -> Sticker? { all.first { $0.id == id } }
}

// MARK: - Goose outfits

/// Things the goose can wear. Stickers unlock them. Drawn on top of the goose picture
/// in its own 320 x 320 grid, flat colors with the same dark outline as the goose.
enum Outfit: String, CaseIterable, Identifiable, Codable {
    case none, scarf, chef, beanie, bow

    var id: String { rawValue }

    var name: String {
        switch self {
        case .none: "none"
        case .scarf: "scarf"
        case .chef: "chef hat"
        case .beanie: "beanie"
        case .bow: "bow"
        }
    }

    /// Stickers needed to unlock it.
    var stickersNeeded: Int {
        switch self {
        case .none: 0
        case .scarf: 1
        case .chef: 3
        case .beanie: 5
        case .bow: 7
        }
    }
}

// MARK: - Friend activity

/// One line in "friends lately". Never includes where anyone is.
struct FeedItem: Identifiable, Hashable {
    let id = UUID()
    let friendID: String
    let text: String
    let when: String

    /// Guess: sample lines until the backend sends real activity from added friends only.
    static let samples: [FeedItem] = [
        FeedItem(friendID: "f-maya", text: "Maya's group picked Sushi Go Round", when: "2h"),
        FeedItem(friendID: "f-leo", text: "Leo earned the speed demon sticker", when: "5h"),
        FeedItem(friendID: "f-zoe", text: "Zoe went to Waffle Wagon with 3 friends", when: "yesterday"),
    ]
}

// MARK: - "Did you go?"

/// A finished pick we haven't asked about yet.
struct PendingVisit: Hashable {
    var placeName: String
    var with: String
}

/// "Which was better?" Binary search through your top list, so a new spot
/// gets its place in two or three taps.
struct RankSession: Identifiable, Hashable {
    let id = UUID()
    let placeName: String
    var low = 0
    var high: Int
    var finalPosition: Int?

    var middle: Int { (low + high) / 2 }
    var done: Bool { finalPosition != nil }
}

// MARK: - Wrapped

/// The yearly recap. Guess: sample numbers until there's a year of real picks.
struct WrappedStats {
    var picks: Int
    var topCuisine = "asian"
    var topCuisineEmoji = "🍜"
    var topCuisineCount = 14
    var topSpot: String
    var topSpotVisits = 6
    var buddyID = "f-maya"
    var buddyMeals = 19
}
