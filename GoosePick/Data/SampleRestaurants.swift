import Foundation

/// Made-up places for testing. None of these are real restaurants.
enum SampleRestaurants {

    static let all: [Restaurant] = [
        make("Tacos El Gordito", .mexican, 1, 4.7, 0.4, "open till 2am", diet: [.vegetarian]),
        make("Noodle Bar 88", .asian, 2, 4.5, 0.7, "open till 11", diet: [.vegetarian, .vegan]),
        make("Slice Society", .pizza, 1, 4.3, 0.3, "open till midnight", diet: [.vegetarian]),
        make("Sundae Service", .dessert, 1, 4.8, 0.9, "open till 10", closesSoon: true, diet: [.vegetarian, .glutenFree]),
        make("Big Bun Burgers", .fastFood, 1, 4.1, 0.5, "open till 1am", diet: []),
        make("Curry Up", .indian, 2, 4.6, 1.8, "open till 10:30", diet: [.vegetarian, .vegan, .halal]),
        make("Pita Pit Stop", .mediterranean, 1, 4.4, 0.6, "open till 11", diet: [.vegetarian, .vegan, .halal]),
        make("Mama Rosa's", .italian, 3, 4.6, 2.4, "open till 10", diet: [.vegetarian]),
        make("Short Stack Diner", .breakfast, 1, 4.2, 1.1, "open 24 hours", diet: [.vegetarian]),
        make("Seoul Bowl", .asian, 2, 4.7, 1.4, "open till 11", diet: [.glutenFree]),
        make("Burrito Barn", .mexican, 1, 4.0, 2.9, "open till midnight", diet: [.vegetarian, .vegan]),
        make("Crust Fund", .pizza, 2, 4.5, 1.6, "open till 11", diet: [.vegetarian, .glutenFree]),
        make("The Melt Down", .american, 1, 4.3, 0.8, "open till 10", closesSoon: true, diet: [.vegetarian]),
        make("Pho Real", .asian, 1, 4.6, 2.2, "open till 10:30", diet: [.glutenFree]),
        make("Halal Cart Co.", .mediterranean, 1, 4.5, 0.2, "open till 3am", diet: [.halal]),
        make("Dough Bros Donuts", .dessert, 1, 4.4, 1.3, "open till 9", diet: [.vegetarian]),
        make("Wing Theory", .fastFood, 2, 4.2, 3.4, "open till 1am", diet: [.glutenFree]),
        make("Tandoori Nights", .indian, 2, 4.4, 4.1, "open till 11", diet: [.vegetarian, .halal]),
        make("Green Fork", .american, 2, 4.5, 1.9, "open till 9", diet: [.vegetarian, .vegan, .glutenFree]),
        make("Sushi Go Round", .asian, 3, 4.7, 3.1, "open till 10", diet: [.glutenFree]),
        make("Waffle Wagon", .breakfast, 1, 4.3, 2.6, "open till 3", diet: [.vegetarian]),
        make("Nonna's Kitchen", .italian, 2, 4.5, 4.6, "open till 10", diet: [.vegetarian]),
        make("Quesadilla Queen", .mexican, 1, 4.4, 1.0, "open till 11", diet: [.vegetarian, .glutenFree]),
        make("Boba & Bao", .asian, 1, 4.6, 0.5, "open till midnight", diet: [.vegetarian]),
        make("The Gilded Fig", .mediterranean, 4, 4.8, 6.5, "open till 11", diet: [.vegetarian, .vegan, .glutenFree]),
        make("Fry Day", .fastFood, 1, 3.9, 0.9, "open till 2am", diet: [.vegetarian, .vegan]),
    ]

    private static func make(
        _ name: String,
        _ cuisine: Cuisine,
        _ price: Int,
        _ rating: Double,
        _ miles: Double,
        _ hours: String,
        closesSoon: Bool = false,
        diet: Set<Dietary>
    ) -> Restaurant {
        let id = name.lowercased().replacingOccurrences(of: " ", with: "-")
        // Spread the placeholder hues so cards don't all look the same.
        let seed = name.unicodeScalars.reduce(0) { ($0 * 31 + Int($1.value)) % 997 }
        let baseHue = Double(seed) / 997.0
        let photos: [RestaurantPhoto] = (0..<4).map { i in
            .placeholder(symbol: cuisine.placeholderSymbol, hue: (baseHue + Double(i) * 0.07).truncatingRemainder(dividingBy: 1))
        }
        return Restaurant(
            id: id,
            name: name,
            cuisine: cuisine,
            priceLevel: price,
            rating: rating,
            ratingCount: Int(rating * 180) + name.count * 7,
            distanceMiles: miles,
            hoursText: hours,
            closesWithinAnHour: closesSoon,
            dietary: diet,
            phone: "555-01\(String(format: "%02d", name.count))",
            latitude: 40.7128 + miles / 69.0 * 0.6,
            longitude: -74.0060 + miles / 52.0 * 0.6,
            photos: photos,
            sourceCredit: "sample data"
        )
    }
}
