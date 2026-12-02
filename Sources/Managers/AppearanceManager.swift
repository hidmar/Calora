import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - AppearanceManager
// Single source of truth for user-facing appearance preferences.
// Observed directly via @Observable so theme switches apply immediately across all tabs.

@Observable
final class AppearanceManager {
    static let shared = AppearanceManager()

    var isDarkMode: Bool {
        didSet {
            UserDefaults.standard.set(isDarkMode, forKey: "isDarkMode")
            applyToWindows()
        }
    }

    var preferredColorScheme: ColorScheme {
        isDarkMode ? .dark : .light
    }

    private init() {
        if let stored = UserDefaults.standard.object(forKey: "isDarkMode") as? Bool {
            self.isDarkMode = stored
        } else {
            let legacy = UserDefaults.standard.string(forKey: "colorSchemePreference")
            self.isDarkMode = (legacy != "light")
        }
    }

    func applyToWindows() {
        #if canImport(UIKit)
        let style: UIUserInterfaceStyle = isDarkMode ? .dark : .light
        DispatchQueue.main.async {
            let windows = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
            for window in windows {
                UIView.transition(with: window, duration: 0.2, options: .transitionCrossDissolve) {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
        #endif
    }
}
