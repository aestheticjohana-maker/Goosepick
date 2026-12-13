import Foundation

enum Links {
    /// Opens the place in Apple Maps. Guess: once real Google Places data is in,
    /// Google's rules also require a "view on Google Maps" option.
    static func maps(for place: Restaurant) -> URL? {
        var parts = URLComponents(string: "https://maps.apple.com/")
        parts?.queryItems = [
            URLQueryItem(name: "q", value: place.name),
            URLQueryItem(name: "ll", value: "\(place.latitude),\(place.longitude)"),
        ]
        return parts?.url
    }

    static func googleMaps(for place: Restaurant) -> URL? {
        var parts = URLComponents(string: "https://www.google.com/maps/search/")
        parts?.queryItems = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "query", value: "\(place.latitude),\(place.longitude)"),
        ]
        return parts?.url
    }

    static func call(_ place: Restaurant) -> URL? {
        guard let phone = place.phone?.filter(\.isNumber), !phone.isEmpty else { return nil }
        return URL(string: "tel://\(phone)")
    }
}
