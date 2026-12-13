import Foundation

/// Where restaurant decks come from.
///
/// Right now the app uses `SampleRestaurantProvider` (made-up places).
/// When Google Places keys exist, add a `GooglePlacesProvider` that conforms
/// to this protocol and swap it in `AppModel`. Nothing else has to change.
protocol RestaurantProvider {
    /// Build a deck for a pick. Should skip places closed at the pick's time.
    func deck(for settings: PickSettings, excluding: Set<String>) async throws -> [Restaurant]
}

enum RestaurantProviderError: Error {
    case locationOff
    case nothingNearby
    case network
}

/// Made-up restaurants so the whole flow works without any API keys.
struct SampleRestaurantProvider: RestaurantProvider {

    func deck(for settings: PickSettings, excluding: Set<String> = []) async throws -> [Restaurant] {
        // Pretend to load for a moment, so the loading state gets exercised.
        try? await Task.sleep(nanoseconds: 600_000_000)

        var places = SampleRestaurants.all.filter { !excluding.contains($0.id) }
        places = places.filter { $0.priceLevel <= settings.maxPrice }
        places = places.filter { $0.distanceMiles <= settings.distance.maxMiles }
        if !settings.cuisines.isEmpty {
            places = places.filter { settings.cuisines.contains($0.cuisine) }
        }
        // Dietary filters apply to the whole deck: if anyone needs vegan, every card has vegan options.
        if !settings.dietary.isEmpty {
            places = places.filter { settings.dietary.isSubset(of: $0.dietary) }
        }
        guard !places.isEmpty else { throw RestaurantProviderError.nothingNearby }
        return Array(places.shuffled().prefix(settings.deckSize))
    }
}
