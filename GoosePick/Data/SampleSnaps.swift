import Foundation

/// Made-up food snaps for the calendar, dated relative to today so the current month has some.
enum SampleSnaps {
    static func make(now: Date = Date()) -> [FoodSnap] {
        let rows: [(days: Int, hour: Int, minute: Int, author: String, what: String, place: String, with: [String])] = [
            (-1, 19, 40, "me", "tacos", "Tacos El Gordito", ["f-maya", "f-jake"]),
            (-1, 19, 52, "f-maya", "tacos", "Tacos El Gordito", ["me", "f-jake"]),
            (-2, 15, 10, "me", "soft serve", "Sundae Service", []),
            (-2, 16, 5, "f-zoe", "taro boba", "Boba & Bao", ["f-ava"]),
            (-3, 13, 20, "f-jake", "double cheeseburger", "Big Bun Burgers", []),
            (-4, 18, 30, "me", "pho", "Pho Real", ["f-priya"]),
            (-5, 20, 0, "f-priya", "paneer curry", "Curry Up", ["f-noah"]),
            (-6, 12, 15, "me", "pepperoni slice", "Slice Society", ["f-jake", "f-leo", "f-sam", "f-noah"]),
            (-8, 10, 0, "me", "pancakes", "Short Stack Diner", []),
            (-11, 17, 45, "me", "boba + bao", "Boba & Bao", ["f-ava", "f-zoe"]),
            (-13, 21, 30, "me", "falafel wrap", "Halal Cart Co.", ["f-maya"]),
        ]
        let cal = Calendar.current
        return rows.enumerated().compactMap { i, r in
            guard let day = cal.date(byAdding: .day, value: r.days, to: now),
                  let date = cal.date(bySettingHour: r.hour, minute: r.minute, second: 0, of: day) else { return nil }
            let place = SampleRestaurants.all.first { $0.name == r.place }
            return FoodSnap(id: "sample-\(i)", date: date, authorID: r.author, what: r.what, place: r.place,
                            withIDs: r.with, photoData: nil,
                            placeholder: place?.photos.first ?? .placeholder(symbol: "🍽️", hue: 0.07))
        }
    }
}
