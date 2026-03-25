import SwiftUI

@main
struct SmartFarmCompanionApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var flockVM = FlockViewModel()
    @StateObject private var eggVM = EggViewModel()
    @StateObject private var feedVM = FeedViewModel()
    @StateObject private var calendarVM = FarmCalendarViewModel()
    @StateObject private var salesVM = SalesViewModel()
    @StateObject private var expensesVM = ExpensesViewModel()
    @StateObject private var farmMapVM = FarmMapViewModel()
    @StateObject private var photoJournalVM = PhotoJournalViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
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
}
