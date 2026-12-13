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
            sourceCredit: "sample data",
            about: details[name]?.about ?? "",
            popular: details[name]?.popular ?? []
        )
    }

    /// Made-up descriptions and popular items, until Google Places fills these in.
    private static let details: [String: (about: String, popular: [String])] = [
        "Tacos El Gordito": ("Street tacos on fresh corn tortillas, griddled to order. Late-night counter with a salsa bar.", ["al pastor tacos", "birria quesadilla with consommé", "elote cup"]),
        "Noodle Bar 88": ("Hand-pulled noodles in rich broths, plus small plates to share.", ["spicy beef noodle soup", "dan dan noodles", "cucumber salad"]),
        "Slice Society": ("New York style pizza by the slice or the whole pie. Quick, cheap, big slices.", ["pepperoni slice", "hot honey square", "garlic knots"]),
        "Sundae Service": ("Small-batch ice cream and soft serve with lots of toppings.", ["matcha soft serve", "brown butter sundae", "affogato"]),
        "Big Bun Burgers": ("Smash burgers, crinkle fries and thick shakes.", ["double smash burger", "animal-style fries", "cookie shake"]),
        "Curry Up": ("North Indian curries, fresh naan and rice bowls. Lots of vegan options.", ["butter chicken", "chana masala", "garlic naan"]),
        "Pita Pit Stop": ("Pitas, bowls and plates with house-made hummus and sauces.", ["chicken shawarma pita", "falafel bowl", "loaded fries with garlic sauce"]),
        "Mama Rosa's": ("Sit-down Italian with fresh pasta and wood-fired dishes. Good for birthdays.", ["vodka rigatoni", "chicken parm", "tiramisu"]),
        "Short Stack Diner": ("Classic diner breakfast all day, open 24 hours.", ["buttermilk pancakes", "chicken and waffles", "breakfast burrito"]),
        "Seoul Bowl": ("Korean rice bowls, fried chicken and stews.", ["bibimbap", "Korean fried chicken", "kimchi jjigae"]),
        "Burrito Barn": ("Big burritos and bowls built your way, cheap and filling.", ["carne asada burrito", "veggie bowl", "chips and guac"]),
        "Crust Fund": ("Sourdough pizza with creative toppings and gluten-free crust.", ["margherita", "mushroom truffle pie", "burrata salad"]),
        "The Melt Down": ("Grilled cheese sandwiches and tomato soup, done many ways.", ["classic grilled cheese and tomato soup", "mac and cheese melt", "pesto melt"]),
        "Pho Real": ("Vietnamese pho, banh mi and fresh rolls.", ["rare beef pho", "lemongrass chicken banh mi", "spring rolls"]),
        "Halal Cart Co.": ("Halal cart classics over rice with white and red sauce. Open till 3am.", ["chicken over rice", "lamb gyro", "falafel platter"]),
        "Dough Bros Donuts": ("Fresh yeast and cake donuts, plus coffee.", ["glazed raised donut", "maple bacon bar", "cold brew"]),
        "Wing Theory": ("Wings in a dozen sauces, from mild to very hot.", ["lemon pepper wings", "honey chipotle wings", "waffle fries"]),
        "Tandoori Nights": ("Tandoor-cooked dishes and curries, family style.", ["tandoori chicken", "lamb rogan josh", "mango lassi"]),
        "Green Fork": ("Salads, grain bowls and wraps with mostly plant-based options.", ["harvest bowl", "crispy tofu wrap", "lemon tahini salad"]),
        "Sushi Go Round": ("Conveyor-belt sushi and hand rolls. Plates priced by color.", ["salmon nigiri", "spicy tuna hand roll", "miso soup"]),
        "Waffle Wagon": ("Liège waffles, sweet or savory, from a counter that closes mid-afternoon.", ["strawberry nutella waffle", "fried chicken waffle", "biscoff waffle"]),
        "Nonna's Kitchen": ("Homestyle Italian, big portions to share.", ["lasagna", "chicken marsala", "cannoli"]),
        "Quesadilla Queen": ("Quesadillas of every kind, plus aguas frescas.", ["birria quesadilla", "mushroom and poblano quesadilla", "horchata"]),
        "Boba & Bao": ("Bubble tea and steamed bao buns.", ["brown sugar boba milk", "pork belly bao", "taro slush"]),
        "The Gilded Fig": ("Dressy Mediterranean small plates and wood-grilled mains.", ["whipped feta with honey", "grilled branzino", "lamb kofta"]),
        "Fry Day": ("Fries and loaded fry baskets with lots of dips.", ["truffle fries", "loaded cheese fries", "sweet potato fries"])
    ]
}
