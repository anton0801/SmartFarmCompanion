import SwiftUI

struct RootView: View {

    @StateObject private var appState = AppState()
    @StateObject private var flockVM = FlockViewModel()
    @StateObject private var eggVM = EggViewModel()
    @StateObject private var feedVM = FeedViewModel()
    @StateObject private var calendarVM = FarmCalendarViewModel()
    @StateObject private var salesVM = SalesViewModel()
    @StateObject private var expensesVM = ExpensesViewModel()
    @StateObject private var farmMapVM = FarmMapViewModel()
    @StateObject private var photoJournalVM = PhotoJournalViewModel()

    var body: some View {
        ZStack {
            if !appState.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    .zIndex(2)
            } else if !appState.isLoggedIn {
                AuthView()
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    .zIndex(1)
            } else {
                MainTabView()
                    .transition(.opacity)
                    .zIndex(0)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: appState.hasCompletedOnboarding)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: appState.isLoggedIn)
        .environmentObject(appState)
        .environmentObject(flockVM)
        .environmentObject(eggVM)
        .environmentObject(feedVM)
        .environmentObject(calendarVM)
        .environmentObject(salesVM)
        .environmentObject(expensesVM)
        .environmentObject(farmMapVM)
        .environmentObject(photoJournalVM)
        .preferredColorScheme(appState.colorScheme)
    }
}
