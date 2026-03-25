import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(0)

            FlocksView()
                .tabItem {
                    Label("Flocks", systemImage: "bird.fill")
                }
                .tag(1)

            EggTrackerView()
                .tabItem {
                    Label("Eggs", systemImage: "oval.fill")
                }
                .tag(2)

            FarmCalendarView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
                .tag(3)

            MoreMenuView()
                .tabItem {
                    Label("More", systemImage: "ellipsis.circle.fill")
                }
                .tag(4)
        }
        .accentColor(.farmGreen)
    }
}

struct MoreMenuView: View {
    @EnvironmentObject var appState: AppState
    @State private var navToFarmMap = false
    @State private var navToFeed = false
    @State private var navToHealth = false
    @State private var navToSales = false
    @State private var navToExpenses = false
    @State private var navToReports = false
    @State private var navToPhotos = false
    @State private var navToDiary = false
    @State private var navToSettings = false

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    NavigationLink(destination: FarmMapView()) {
                        MoreMenuCard(icon: "map.fill", title: "Farm Map", color: .farmGreen)
                    }
                    NavigationLink(destination: FeedManagerView()) {
                        MoreMenuCard(icon: "bag.fill", title: "Feed Manager", color: .farmBrown)
                    }
                    NavigationLink(destination: HealthMonitorView()) {
                        MoreMenuCard(icon: "heart.fill", title: "Health Monitor", color: .farmRed)
                    }
                    NavigationLink(destination: SalesTrackerView()) {
                        MoreMenuCard(icon: "dollarsign.circle.fill", title: "Sales", color: .farmBlue)
                    }
                    NavigationLink(destination: ExpensesView()) {
                        MoreMenuCard(icon: "creditcard.fill", title: "Expenses", color: .farmOrange)
                    }
                    NavigationLink(destination: ReportsView()) {
                        MoreMenuCard(icon: "chart.bar.fill", title: "Reports", color: .farmPurple)
                    }
                    NavigationLink(destination: PhotoJournalView()) {
                        MoreMenuCard(icon: "photo.stack.fill", title: "Photo Journal", color: .farmGreenLight)
                    }
                    NavigationLink(destination: DiaryView()) {
                        MoreMenuCard(icon: "book.fill", title: "Diary", color: .farmYellow)
                    }
                }
                .padding()

                Divider().padding(.horizontal)

                NavigationLink(destination: SettingsView()) {
                    HStack {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.farmGreen)
                        Text("Settings")
                            .font(FarmFont.body())
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                .padding(.vertical, 8)
            }
            .navigationTitle(appState.farmName)
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct MoreMenuCard: View {
    let icon: String
    let title: String
    let color: Color
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 56, height: 56)
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(color)
            }
            Text(title)
                .font(FarmFont.body(14))
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .farmCard()
        .scaleEffect(pressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: pressed)
    }
}
