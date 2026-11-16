import SwiftUI

// MARK: - AppearanceManager
// Single source of truth for user-facing appearance preferences.
// Values are persisted via @AppStorage so they survive app restarts.

@Observable
final class AppearanceManager {
    static let shared = AppearanceManager()

    // Raw string stored in UserDefaults: "dark" | "light" | "system"
    @ObservationIgnored
    @AppStorage("colorSchemePreference") var colorSchemeRaw: String = "dark"

    @ObservationIgnored
    @AppStorage("useLiquidGlass") var useLiquidGlass: Bool = true

    private init() {}

    /// Resolved SwiftUI ColorScheme, or nil to follow the system setting.
    var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light":  return .light
        case "dark":   return .dark
        default:       return nil   // "system"
        }
    }
}

