import UIKit

/// Small taps when something real happens. See "Motion and haptics" in the brief.
@MainActor
enum Haptics {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    /// Two quick taps for the match reveal.
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
