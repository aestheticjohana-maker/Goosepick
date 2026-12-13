import Foundation

/// The signed-in person. Sign up is phone or email plus a one-time code, no passwords.
struct Account: Codable, Hashable {
    var firstName: String
    /// Unique, changeable. Lowercase letters, numbers, dots and underscores.
    var username: String
    /// The phone number or email they signed in with. Never shown to friends.
    var contact: String

    var asFriend: Friend { Friend(id: "me", firstName: firstName, username: username) }

    static func isValidUsername(_ name: String) -> Bool {
        name.range(of: "^[a-z0-9._]{3,20}$", options: .regularExpression) != nil
    }
}

/// Light, dark, or follow the phone's setting.
enum Appearance: String, Codable {
    case system, light, dark
}
