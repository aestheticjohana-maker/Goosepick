import Foundation

// MARK: - People

struct Friend: Identifiable, Hashable, Codable {
    let id: String
    var firstName: String
    var username: String
    /// Optional profile photo. Without one, the app shows initials on a Creamsicle circle.
    var photoURL: URL?

    var initials: String {
        String(firstName.prefix(1)).uppercased()
    }
}

struct SavedGroup: Identifiable, Hashable, Codable {
    let id: String
    var name: String
    var memberIDs: [String]
}

// MARK: - Restaurants

enum Cuisine: String, CaseIterable, Identifiable, Codable {
    case fastFood = "fast food"
    case asian
    case mexican
    case pizza
    case dessert
    case american
    case italian
    case indian
    case mediterranean
    case breakfast

    var id: String { rawValue }
    var label: String { rawValue }

    /// Used only by the sample photos until real Google Places photos are wired in.
    var placeholderSymbol: String {
        switch self {
        case .fastFood: "🍔"
        case .asian: "🍜"
        case .mexican: "🌮"
        case .pizza: "🍕"
        case .dessert: "🍦"
        case .american: "🥪"
        case .italian: "🍝"
        case .indian: "🍛"
        case .mediterranean: "🥙"
        case .breakfast: "🥞"
        }
    }
}

enum Dietary: String, CaseIterable, Identifiable, Codable {
    case vegetarian
    case vegan
    case halal
    case glutenFree = "gluten-free"

    var id: String { rawValue }
    var label: String { rawValue }
}

/// A photo of a place. Sample data uses placeholders; Google Places will use `.remote`.
enum RestaurantPhoto: Hashable, Codable {
    /// A warm gradient with a big food emoji. Stands in for a real photo.
    case placeholder(symbol: String, hue: Double)
    /// A real photo. Google requires the photographer's name wherever it's shown.
    case remote(url: URL, photographer: String)
}

struct Restaurant: Identifiable, Hashable, Codable {
    let id: String
    var name: String
    var cuisine: Cuisine
    /// 1 to 4 ($ to $$$$).
    var priceLevel: Int
    var rating: Double
    var ratingCount: Int
    var distanceMiles: Double
    /// e.g. "open till 11"
    var hoursText: String
    var closesWithinAnHour: Bool
    var dietary: Set<Dietary>
    var phone: String?
    var latitude: Double
    var longitude: Double
    var photos: [RestaurantPhoto]
    /// "Google Maps" for real data. Sample data says so plainly.
    var sourceCredit: String
    /// What the place sells, one or two sentences. Shown when you tap a card.
    var about: String = ""
    /// Its most popular items, best first.
    var popular: [String] = []

    var priceText: String { String(repeating: "$", count: max(1, min(4, priceLevel))) }

    var distanceText: String {
        distanceMiles < 0.2 ? "right here" : String(format: "%.1f mi", distanceMiles)
    }

    /// "4.6 ★ · mexican · $$ · 0.4 mi"
    var infoLine: String {
        [String(format: "%.1f ★", rating), cuisine.label, priceText, distanceText].joined(separator: " · ")
    }
}

// MARK: - Picks

enum PickWhere: Hashable, Codable {
    case nearMe
    case somewhere(String)

    var label: String {
        switch self {
        case .nearMe: "near me"
        case .somewhere(let place): place.isEmpty ? "somewhere else" : "near \(place)"
        }
    }
}

enum PickDistance: String, CaseIterable, Identifiable, Codable {
    case walk, shortDrive = "short drive", anywhere
    var id: String { rawValue }
    var label: String { rawValue }
    var maxMiles: Double {
        switch self {
        case .walk: 1.0
        case .shortDrive: 5.0
        case .anywhere: .infinity
        }
    }
}

struct PickSettings: Hashable, Codable {
    /// nil = now. A date = plan for later.
    var startsAt: Date? = nil
    var location: PickWhere = .nearMe
    var distance: PickDistance = .shortDrive
    /// Highest price step allowed, 1 to 4.
    var maxPrice: Int = 2
    var minutesToSwipe: Int = Theme.Defaults.pickMinutes
    var cuisines: Set<Cuisine> = []
    var dietary: Set<Dietary> = []
    /// Off = anonymous ("4 of 5 liked this"). On = names show after the reveal.
    var showWhoLiked: Bool = false
    var deckSize: Int = Theme.Defaults.deckSize
    var isSpeedPick: Bool = false

    static func speed(lastPrice: Int) -> PickSettings {
        var s = PickSettings()
        s.location = .nearMe
        s.maxPrice = lastPrice
        s.minutesToSwipe = Theme.Defaults.speedPickMinutes
        s.deckSize = Theme.Defaults.speedDeckSize
        s.isSpeedPick = true
        return s
    }
}

/// Right = goose (yes). Left = duck (no).
enum Vote: String, Codable {
    case goose, duck
}

/// Someone in a pick, including you.
struct Participant: Identifiable, Hashable {
    var friend: Friend
    var isMe: Bool = false
    var joined: Bool = false
    var swipedCount: Int = 0
    var finished: Bool = false
    var left: Bool = false
    var id: String { friend.id }
}

/// A finished pick, shown on home and in history.
struct PastPick: Identifiable, Hashable {
    let id: String
    var winner: Restaurant
    var people: [Friend]
    var date: Date
}

// MARK: - Food calendar

/// A photo of something someone ate, alone or with friends. Shows on that day's calendar tile.
struct FoodSnap: Identifiable, Hashable {
    let id: String
    var date: Date
    /// Who posted it: "me" or a friend's id.
    var authorID: String
    var what: String
    /// Optional place name.
    var place: String
    /// Everyone else who was there (ids, may include "me" on a friend's snap). Empty = solo.
    var withIDs: [String]
    /// The photo, compressed JPEG. Sample snaps have none and show a placeholder.
    var photoData: Data?
    /// Placeholder look when there's no photo yet.
    var placeholder: RestaurantPhoto
}
