import SwiftUI
import UIKit
import CoreText

// MARK: - The one place for colors, type, shapes and motion.
//
// Every screen pulls from here. Change a value once and it changes everywhere.
// Names match the design brief (Feather, Cream, Creamsicle, Beak, ...).
// Each color has a light and a dark value, and the phone switches between
// them automatically.

enum Theme {

    // MARK: Colors

    enum Colors {
        // "Sunset meadows" palette (johana, Dec 13): sage kiss, amber dusk, lemon sorbet,
        // each with a light version. Flat fills only, never gradients.

        /// Main background on every screen that isn't a full-bleed photo.
        static let feather    = Color(light: 0xFFFDF2, dark: 0x1C1B14)
        /// Cards, sheets, chat, list rows. Lemon sorbet light.
        static let cream      = Color(light: 0xFFF8CE, dark: 0x2A2818)
        /// Big soft fills: selected chips, initials circles. Amber dusk light. Never a button.
        static let creamsicle = Color(light: 0xFFE0C3, dark: 0x47321F)
        /// The one accent. One main button per screen, the match moment, the like state. Amber dusk.
        static let beak       = Color(light: 0xFDB467, dark: 0xFDB467)
        /// Pressed buttons, and amber used as text on a light background (darker so it reads).
        static let deepBeak   = Color(light: 0xB4600F, dark: 0xFDB467)
        /// Headlines, body text, icons, outlines.
        static let crayon     = Color(light: 0x3A2A20, dark: 0xF6EEE4)
        /// Timestamps, helper text, "3 of 5 done".
        static let hatGray    = Color(light: 0x8A7B6E, dark: 0xBFB2A5)
        /// Hairlines, disabled states, empty avatar circles.
        static let hatLight   = Color(light: 0xEDE6C4, dark: 0x44402C)

        // Welcome screen scenery: flat shapes. Blue sky, white clouds, sage hills.
        // Night version in dark mode.
        static let sky        = Color(light: 0xCDE6F6, dark: 0x1F2236)
        static let moon       = Color(light: 0xF3EEE8, dark: 0xF3EEE8)
        static let cloud      = Color(light: 0xFFFFFF, dark: 0x34374F)
        static let hillFar    = Color(light: 0xE3EDB5, dark: 0x2A3220)
        static let hillMid    = Color(light: 0xD6E499, dark: 0x343F24)
        static let hillNear   = Color(light: 0xC3D57A, dark: 0x3F4C29)
        static let grassLight = Color(light: 0xF8FCE1, dark: 0x7C8F48)
        static let grassDark  = Color(light: 0xA9BE5A, dark: 0x252D18)

        /// White for the top of home and the recent picks card (johana: less yellow).
        static let mist       = Color(light: 0xFFFFFF, dark: 0x262521)

        /// Text that sits on a Beak button. Crayon in both modes.
        static let onBeak     = Color(light: 0x2A1D15, dark: 0x2A1D15)
        /// Flat box behind text on photos. No gradients anywhere in the app.
        static let photoPanel = Color(light: 0xFFFDF2, dark: 0x1C1B14)
        /// Text on top of photos. Photos are pastel, so this is Crayon.
        static let onPhoto    = Color(light: 0x3A2A20, dark: 0xF6EEE4)

        // The rest of the palette. Names kept from the old palette so views don't change.
        /// Lemon sorbet. The top of home.
        static let butter     = Color(light: 0xF9E46F, dark: 0x4A4220)
        /// Sage kiss. Waiting room, "goose" side.
        static let mint       = Color(light: 0xD6E499, dark: 0x36401F)
        /// Sage kiss light.
        static let skyPastel  = Color(light: 0xF8FCE1, dark: 0x262B1A)
        /// Amber dusk at full strength, for fills.
        static let blush      = Color(light: 0xFDB467, dark: 0x5A3A1C)
        /// A soft lemon between sorbet and sorbet light.
        static let lavender   = Color(light: 0xFCEFA0, dark: 0x45401E)
        /// Avatar circles cycle through these so friends are easy to tell apart.
        static let avatarFills = [creamsicle, mint, butter, skyPastel, blush, lavender]

        /// A palette fill for placeholder photos, picked from a hue so each place keeps its color.
        static func pastel(hue: Double) -> Color {
            let fills = [mint, creamsicle, butter, blush, lavender, skyPastel]
            let h = hue.truncatingRemainder(dividingBy: 1)
            return fills[Int((h < 0 ? h + 1 : h) * 6) % 6]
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

    // MARK: Logo font

    /// Grandstander Black (SIL Open Font License, see Resources/Fonts) is the hand-drawn
    /// font for the "GoosePick" wordmark only. Everything else stays on the system font.
    enum Typography {
        static let logoFontName = "Grandstander-Black"

        static func logo(size: CGFloat) -> Font {
            Font.custom(logoFontName, fixedSize: size)
        }

        /// Registers the bundled font so it works without editing Info.plist.
        static func registerFonts() {
            guard UIFont(name: logoFontName, size: 12) == nil,
                  let url = Bundle.main.url(forResource: logoFontName, withExtension: "ttf")
            else { return }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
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

extension Color {
    /// One fixed color, same in light and dark mode (posters like Wrapped).
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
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
