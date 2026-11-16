import UIKit

/// Centralized haptic feedback engine with semantic, named events.
/// Use `HapticManager.shared.xxx()` from any thread — calls are
/// automatically bounced to the main thread.
final class HapticManager {
    static let shared = HapticManager()
    private init() {}

    // MARK: - Lazy generators (instantiated once, reused)
    private lazy var impact_light   = UIImpactFeedbackGenerator(style: .light)
    private lazy var impact_medium  = UIImpactFeedbackGenerator(style: .medium)
    private lazy var impact_heavy   = UIImpactFeedbackGenerator(style: .heavy)
    private lazy var impact_rigid   = UIImpactFeedbackGenerator(style: .rigid)
    private lazy var impact_soft    = UIImpactFeedbackGenerator(style: .soft)
    private lazy var notification   = UINotificationFeedbackGenerator()
    private lazy var selection      = UISelectionFeedbackGenerator()

    // MARK: - Semantic API

    /// User taps a minor interactive element (water chip, day pill)
    func tap() {
        fire { self.impact_light.impactOccurred() }
    }

    /// Alias for tap()
    func light() {
        tap()
    }

    /// User taps a primary action button (log meal, save)
    func action() {
        fire { self.impact_medium.impactOccurred() }
    }

    /// User confirms a significant action (Done on ResultsView)
    func confirm() {
        fire { self.impact_rigid.impactOccurred() }
    }

    /// A new meal has been successfully logged
    func mealLogged() {
        fire { self.notification.notificationOccurred(.success) }
    }

    /// User reaches their calorie goal for the day
    func goalReached() {
        fire {
            self.notification.notificationOccurred(.success)
        }
    }

    /// User extends their logging streak
    func streakExtended() {
        fire {
            self.impact_heavy.impactOccurred(intensity: 0.8)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                self.impact_medium.impactOccurred(intensity: 0.6)
            }
        }
    }

    /// User deletes or performs a destructive action
    func destructive() {
        fire { self.notification.notificationOccurred(.warning) }
    }

    /// An error occurred
    func error() {
        fire { self.notification.notificationOccurred(.error) }
    }

    /// Subtle selection change (picker row, tab switch)
    func selectionChange() {
        fire { self.selection.selectionChanged() }
    }

    /// Soft bounce — e.g., serving multiplier stepper
    func soft() {
        fire { self.impact_soft.impactOccurred() }
    }

    // MARK: - Internal dispatcher

    private func fire(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }
}
