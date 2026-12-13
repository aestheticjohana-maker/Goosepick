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
        static let feather    = Color(light: 0xFFFFFF, dark: 0x1C1614)
        /// Cards, sheets, chat, list rows. The vanilla part of the creamsicle.
        static let cream      = Color(light: 0xFFF3EA, dark: 0x2A1F1A)
        /// Big soft fills: top of home, waiting room, selected chips, initials circles. Never a button.
        static let creamsicle = Color(light: 0xFFC9A3, dark: 0x4A2E20)
        /// The one accent. One main button per screen, the match moment, the like state.
        static let beak       = Color(light: 0xEE6A2E, dark: 0xEE6A2E)
        /// Pressed buttons, and orange used as text on a light background.
        /// Guess: the brief has no dark value, so this uses a lighter orange that reads on dark Cream.
        static let deepBeak   = Color(light: 0xBF4B19, dark: 0xF4894F)
        /// Headlines, body text, icons, outlines.
        static let crayon     = Color(light: 0x1F1B18, dark: 0xF3EEE8)
        /// Timestamps, helper text, "3 of 5 done".
        static let hatGray    = Color(light: 0x6F6A65, dark: 0xB5ADA6)
        /// Hairlines, disabled states, empty avatar circles.
        /// Guess: the brief has no dark value for this one.
        static let hatLight   = Color(light: 0xD9D5D0, dark: 0x4A423D)

        // Welcome screen scenery: flat shapes. Blue sky, white clouds, rolling green hills.
        // Night version in dark mode.
        static let sky        = Color(light: 0x92C4EA, dark: 0x1B1730)
        static let moon       = Color(light: 0xF3EEE8, dark: 0xF3EEE8)
        static let cloud      = Color(light: 0xFFFFFF, dark: 0x3A3458)
        static let hillFar    = Color(light: 0x6E9B3A, dark: 0x1C3519)
        static let hillMid    = Color(light: 0x8DB843, dark: 0x24451F)
        static let hillNear   = Color(light: 0xA8CF52, dark: 0x2E5828)
        static let grassLight = Color(light: 0xC9E57E, dark: 0x3E6E35)
        static let grassDark  = Color(light: 0x7FA83C, dark: 0x1E3B1B)

        /// Text that sits on a Beak button. Crayon in both modes (about 5.5:1 contrast).
        static let onBeak     = Color(light: 0x1F1B18, dark: 0x1F1B18)
        /// Flat dark box behind text on photos. No gradients anywhere in the app.
        static let photoPanel = Color(red: 24 / 255, green: 18 / 255, blue: 14 / 255).opacity(0.8)
        /// Text on top of photos.
        static let onPhoto    = Color.white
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
