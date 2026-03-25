import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var flockVM: FlockViewModel
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var feedVM: FeedViewModel
    @EnvironmentObject var calendarVM: FarmCalendarViewModel

    @State private var showWeather = false
    @State private var currentHour = Calendar.current.component(.hour, from: Date())

    var greeting: String {
        switch currentHour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    var greetingEmoji: String {
        switch currentHour {
        case 5..<12: return "🌅"
        case 12..<17: return "☀️"
        default: return "🌙"
        }
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero header
                    DashboardHeader(
                        greeting: greeting,
                        emoji: greetingEmoji,
                        name: appState.userName.isEmpty ? "Farmer" : appState.userName,
                        farmName: appState.farmName,
                        healthStatus: flockVM.overallFarmHealth()
                    )

                    // Alert banners
                    if !feedVM.criticalStockItems.isEmpty {
                        AlertBanner(
                            icon: "exclamationmark.triangle.fill",
                            message: "\(feedVM.criticalStockItems.count) feed stock(s) critically low",
                            color: .farmRed
                        )
                    }
                    if !calendarVM.overdueEvents.isEmpty {
                        AlertBanner(
                            icon: "clock.fill",
                            message: "\(calendarVM.overdueEvents.count) overdue farm event(s)",
                            color: .farmOrange
                        )
                    }

                    // Key stats
                    FarmSectionHeader(title: "Today's Overview")

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: "Eggs Today",
                            value: "\(eggVM.todayTotal)",
                            icon: "oval.fill",
                            color: .farmYellow,
                            subtitle: "~\(eggVM.totalCollectedThisWeek()) this week"
                        )
                        StatCard(
                            title: "Active Birds",
                            value: "\(flockVM.totalBirds)",
                            icon: "bird.fill",
                            color: .farmGreen,
                            subtitle: "\(flockVM.flocks.filter { $0.isActive }.count) flocks"
                        )
                        StatCard(
                            title: "Feed Stock",
                            value: String(format: "%.0f kg", feedVM.totalFeedKg),
                            icon: "bag.fill",
                            color: feedVM.criticalStockItems.isEmpty ? .farmBrown : .farmRed,
                            subtitle: feedVM.lowStockItems.isEmpty ? "All stocked" : "\(feedVM.lowStockItems.count) low"
                        )
                        StatCard(
                            title: "Health Score",
                            value: "\(flockVM.flocks.isEmpty ? 0 : flockVM.healthScore(for: flockVM.flocks[0]))%",
                            icon: "heart.fill",
                            color: flockVM.overallFarmHealth().color,
                            subtitle: flockVM.overallFarmHealth().displayName
                        )
                    }
                    .padding(.horizontal)

                    // Flocks overview
                    if !flockVM.flocks.isEmpty {
                        FarmSectionHeader(title: "My Flocks", actionTitle: "See All") {}

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(flockVM.flocks.filter { $0.isActive }) { flock in
                                    NavigationLink(destination: FlockDetailView(flock: flock)) {
                                        FlockMiniCard(flock: flock)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Upcoming events
                    if !calendarVM.upcomingEvents.isEmpty {
                        FarmSectionHeader(title: "Upcoming Events")

                        VStack(spacing: 8) {
                            ForEach(calendarVM.upcomingEvents.prefix(3)) { event in
                                EventRow(event: event)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Egg trend mini chart
                    FarmSectionHeader(title: "Egg Production (7 days)")
                    EggMiniChart(records: Array(eggVM.last30Days().suffix(7)))
                        .padding(.horizontal)

                    Spacer(minLength: 20)
                }
                .padding(.top, 8)
            }
            .navigationTitle("")
            .navigationBarHidden(true)
        }
    }
}

struct DashboardHeader: View {
    let greeting: String
    let emoji: String
    let name: String
    let farmName: String
    let healthStatus: HealthStatus
    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient.farmGreenGradient
                .frame(height: 160)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(greeting), \(name) \(emoji)")
                            .font(FarmFont.headline(16))
                            .foregroundColor(.white.opacity(0.85))
                        Text(farmName)
                            .font(FarmFont.title(22))
                            .foregroundColor(.white)
                    }
                    Spacer()
                    HealthBadge(status: healthStatus)
                        .padding(.trailing, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .offset(y: appeared ? 0 : 20)
            .opacity(appeared ? 1 : 0)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
    }
}

struct AlertBanner: View {
    let icon: String
    let message: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(message)
                .font(FarmFont.caption())
                .foregroundColor(.primary)
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.1))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.3), lineWidth: 1))
        .padding(.horizontal)
    }
}

struct FlockMiniCard: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(flock.type.icon)
                    .font(.system(size: 24))
                Spacer()
                HealthBadge(status: flockVM.healthStatus(for: flock))
            }
            Text(flock.name)
                .font(FarmFont.headline(14))
                .foregroundColor(.primary)
            Text("\(flock.count) birds")
                .font(FarmFont.caption())
                .foregroundColor(.secondary)
            Text("\(flock.ageInWeeks)w old")
                .font(FarmFont.caption())
                .foregroundColor(.farmGreen)
            if flock.type == .layers {
                HStack(spacing: 4) {
                    Image(systemName: "oval.fill")
                        .foregroundColor(.farmYellow)
                        .font(.system(size: 10))
                    Text("~\(flock.predictedEggsPerDay)/day")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(14)
        .frame(width: 150)
        .farmCard()
    }
}

struct EventRow: View {
    let event: FarmEvent
    @State private var appeared = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(event.type.color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: event.type.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(event.type.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                Text(event.date, style: .relative)
                    .font(FarmFont.caption(12))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(event.date, style: .date)
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
        }
        .padding(12)
        .farmCard()
        .offset(x: appeared ? 0 : 30)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.05)) {
                appeared = true
            }
        }
    }
}

struct EggMiniChart: View {
    let records: [EggRecord]
    @State private var appeared = false

    var maxEggs: Int { records.map { $0.collected }.max() ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(records) { record in
                    let ratio = CGFloat(record.collected) / CGFloat(maxEggs)
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [.farmYellow, .farmYellowLight],
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .frame(height: appeared ? ratio * 80 : 0)
                        Text(dayLabel(from: record.date))
                            .font(FarmFont.caption(9))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: appeared)
            .frame(maxWidth: .infinity)
            .padding(16)
            .farmCard()
        }
        .onAppear { appeared = true }
    }

    private func dayLabel(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(2))
    }
}
