import SwiftUI
import Combine

class AppState: ObservableObject {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("isLoggedIn") var isLoggedIn: Bool = false
    @AppStorage("themeMode") private var themeRaw: String = "system"
    @AppStorage("farmName") var farmName: String = "My Farm"
    @AppStorage("userName") var userName: String = ""
    @AppStorage("userEmail") var userEmail: String = ""
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true
    @AppStorage("dailyReminderTime") var dailyReminderTimeRaw: Double = 7 * 3600
    @AppStorage("temperatureUnit") var temperatureUnit: String = "C"
    @AppStorage("weightUnit") var weightUnit: String = "kg"
    @AppStorage("currencySymbol") var currencySymbol: String = "$"

    @Published var showSplash: Bool = true

    var themeMode: ThemeMode {
        get { ThemeMode(rawValue: themeRaw) ?? .system }
        set { themeRaw = newValue.rawValue }
    }

    var colorScheme: ColorScheme? {
        switch themeMode {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }

    func logout() {
        isLoggedIn = false
        hasCompletedOnboarding = false
    }
}

enum ThemeMode: String, CaseIterable {
    case light = "light"
    case dark = "dark"
    case system = "system"

    var displayName: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .system: return "System"
        }
    }
}
