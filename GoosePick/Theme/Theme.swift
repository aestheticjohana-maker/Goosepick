import SwiftUI
import UIKit

// MARK: - The one place for colors, type, shapes and motion.
//
// Every screen pulls from here. Change a value once and it changes everywhere.
// Names match the design brief (Feather, Cream, Creamsicle, Beak, ...).
// Each color has a light and a dark value, and the phone switches between
// them automatically.

enum Theme {

    // MARK: Colors

    enum Colors {
        /// Main background on every screen that isn't a full-bleed photo.
        static let feather    = Color(light: 0xFFF9EF, dark: 0x1E1A17)
        /// Cards, sheets, chat, list rows. The vanilla part of the creamsicle.
        static let cream      = Color(light: 0xFFF0D4, dark: 0x2B241F)
        /// Big soft fills: top of home, waiting room, selected chips, initials circles. Never a button.
        static let creamsicle = Color(light: 0xFFDCC2, dark: 0x4A3426)
        /// The one accent. One main button per screen, the match moment, the like state.
        static let beak       = Color(light: 0xEE6A2E, dark: 0xEE6A2E)
        /// Pressed buttons, and orange used as text on a light background.
        /// Guess: the brief has no dark value, so this uses a lighter orange that reads on dark Cream.
        static let deepBeak   = Color(light: 0xBF4B19, dark: 0xF4894F)
        /// Headlines, body text, icons, outlines.
        static let crayon     = Color(light: 0x3A2A20, dark: 0xF6EEE4)
        /// Timestamps, helper text, "3 of 5 done".
        static let hatGray    = Color(light: 0x8A7B6E, dark: 0xBFB2A5)
        /// Hairlines, disabled states, empty avatar circles.
        /// Guess: the brief has no dark value for this one.
        static let hatLight   = Color(light: 0xEADFCF, dark: 0x4A4038)

        // Welcome screen scenery: flat shapes. Blue sky, white clouds, rolling green hills.
        // Night version in dark mode.
        static let sky        = Color(light: 0xCDE6F6, dark: 0x1F2236)
        static let moon       = Color(light: 0xF3EEE8, dark: 0xF3EEE8)
        static let cloud      = Color(light: 0xFFFFFF, dark: 0x34374F)
        static let hillFar    = Color(light: 0xC3E0AE, dark: 0x22382B)
        static let hillMid    = Color(light: 0xADD494, dark: 0x2A4531)
        static let hillNear   = Color(light: 0x96C77E, dark: 0x335337)
        static let grassLight = Color(light: 0xD6ECC2, dark: 0x5E8F55)
        static let grassDark  = Color(light: 0x7FB066, dark: 0x1E3A23)

        /// Text that sits on a Beak button. Crayon in both modes (about 5.5:1 contrast).
        static let onBeak     = Color(light: 0x2A1D15, dark: 0x2A1D15)
        /// Flat dark box behind text on photos. No gradients anywhere in the app.
        static let photoPanel = Color(light: 0xFFF9EF, dark: 0x1E1A17)
        /// Text on top of photos. Photos are pastel now, so this is Crayon.
        static let onPhoto    = Color(light: 0x3A2A20, dark: 0xF6EEE4)

        // Soft pastels (johana's "smooth vibes"). Flat fills only, never gradients.
        static let butter     = Color(light: 0xFFE7A8, dark: 0x4A3F22)
        static let mint       = Color(light: 0xD3EBC6, dark: 0x2C4030)
        static let skyPastel  = Color(light: 0xCFE6F5, dark: 0x263646)
        static let blush      = Color(light: 0xF9D5DA, dark: 0x4A2E34)
        static let lavender   = Color(light: 0xE2DAF3, dark: 0x3A3350)
        // Deeper pastels for the pick screen's background shapes.
        static let petal      = Color(light: 0xF4AFC0, dark: 0x6A3A47)
        static let leaf       = Color(light: 0xA8D69A, dark: 0x2F5236)
        static let vine       = Color(light: 0xA9CBEA, dark: 0x2E4660)
        /// Avatar circles cycle through these so friends are easy to tell apart.
        static let avatarFills = [creamsicle, mint, skyPastel, blush, butter, lavender]

        /// A pastel for placeholder photos, from a hue. Light and dark versions.
        static func pastel(hue: Double) -> Color {
            Color(uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(hue: hue, saturation: 0.35, brightness: 0.3, alpha: 1)
                    : UIColor(hue: hue, saturation: 0.26, brightness: 0.97, alpha: 1)
            })
        }
    }

    // MARK: Type (four sizes, two weights, system font)

    enum TextStyle {
        case bigMoment   // 34 bold  "everyone's down for Tacos El Gordo"
        case title       // 24 bold  restaurant name on the card
        case body        // 16 regular
        case bodyBold    // 16 bold, for buttons
        case small       // 13 regular
        case credit      // 11 regular, photo credits only

        var size: CGFloat {
            switch self {
            case .bigMoment: 34
            case .title: 24
            case .body, .bodyBold: 16
            case .small: 13
            case .credit: 11
            }
        }

        var weight: Font.Weight {
            switch self {
            case .bigMoment, .title, .bodyBold: .bold
            default: .regular
            }
        }

        /// About -2% letter spacing on 24 pt and up, so big text doesn't look like a template.
        var tracking: CGFloat { size >= 24 ? -0.02 * size : 0 }

        var font: Font { .system(size: size, weight: weight) }
    }

    // MARK: Shapes and spacing

    enum Layout {
        static let cardRadius: CGFloat = 20
        static let buttonHeight: CGFloat = 54
        static let rowRadius: CGFloat = 16
        static let screenPadding: CGFloat = 20
        static let gap: CGFloat = 12
        static let avatarSize: CGFloat = 36
        static let maxVisibleAvatars = 5
        /// Smallest the goose ever gets. Below this the crayon lines blur.
        static let minGooseSize: CGFloat = 32
    }

    // MARK: Motion

    enum Motion {
        /// Springs, not fades. Response about 0.35 s, light damping.
        static let spring = Animation.spring(response: 0.35, dampingFraction: 0.72)
        static let bouncy = Animation.spring(response: 0.35, dampingFraction: 0.55)
        /// The match reveal is the payoff, so it gets about a second.
        static let reveal = Animation.spring(response: 0.9, dampingFraction: 0.8)
        /// Used instead of springs when Reduce Motion is on.
        static let fade = Animation.easeInOut(duration: 0.25)
        /// How far a card has to travel before the swipe counts.
        static let swipeThreshold: CGFloat = 110
        static let buttonPressScale: CGFloat = 0.96
    }

    // MARK: Pick defaults

    enum Defaults {
        static let pickMinutes = 10
        static let speedPickMinutes = 5
        static let deckSize = 20
        static let speedDeckSize = 10   // Guess from the brief: about 10 for speed picks.
        static let timerChoices = [5, 10, 30, 60]
    }
}

// MARK: - Helpers

extension Color {
    /// A color with separate light and dark mode values, written as hex like 0xEE6A2E.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    /// Apply one of the four type styles, with the right tracking.
    func gpText(_ style: Theme.TextStyle) -> some View {
        self.font(style.font).tracking(style.tracking)
    }
}

extension Text {
    /// Countdowns and "3/5 done" use same-width digits so they don't jiggle.
    func tabular() -> Text { self.monospacedDigit() }
}
