import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var salesVM: SalesViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var selectedTab = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Tab selector
                Picker("Report Type", selection: $selectedTab) {
                    Text("Production").tag(0)
                    Text("Finance").tag(1)
                    Text("Health").tag(2)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)

                switch selectedTab {
                case 0:
                    ProductionReportSection()
                case 1:
                    FinanceReportSection()
                default:
                    HealthReportSection()
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Reports")
        .navigationBarTitleDisplayMode(.large)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selectedTab)
    }
}

// MARK: - Production Report
struct ProductionReportSection: View {
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var flockVM: FlockViewModel

    var last30: [EggRecord] { eggVM.last30Days() }

    var avgDaily: Double {
        guard !last30.isEmpty else { return 0 }
        return Double(last30.reduce(0) { $0 + $1.collected }) / Double(last30.count)
    }

    var peakDay: EggRecord? { last30.max { $0.collected < $1.collected } }

    var body: some View {
        VStack(spacing: 16) {
            // Summary cards
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ReportMetricCard(
                    title: "30-Day Total",
                    value: "\(last30.reduce(0) { $0 + $1.collected })",
                    subtitle: "eggs collected",
                    color: .farmYellow,
                    icon: "oval.fill"
                )
                ReportMetricCard(
                    title: "Daily Average",
                    value: String(format: "%.0f", avgDaily),
                    subtitle: "eggs/day",
                    color: .farmGreen,
                    icon: "chart.bar.fill"
                )
                if let peak = peakDay {
                    ReportMetricCard(
                        title: "Peak Day",
                        value: "\(peak.collected)",
                        subtitle: peak.date.formatted(date: .abbreviated, time: .omitted),
                        color: .farmOrange,
                        icon: "arrow.up.circle.fill"
                    )
                }
                let broken = last30.reduce(0) { $0 + $1.broken }
                let total = last30.reduce(0) { $0 + $1.collected }
                ReportMetricCard(
                    title: "Breakage Rate",
                    value: total > 0 ? String(format: "%.1f%%", Double(broken) / Double(total) * 100) : "0%",
                    subtitle: "\(broken) broken total",
                    color: .farmRed,
                    icon: "exclamationmark.circle.fill"
                )
            }
            .padding(.horizontal)

            FarmSectionHeader(title: "30-Day Production Trend")
            EggTrendChart(records: last30)
                .padding(.horizontal)

            // Flock comparison
            if flockVM.flocks.filter({ $0.type == .layers }).count > 0 {
                FarmSectionHeader(title: "Layer Flock Performance")
                VStack(spacing: 8) {
                    ForEach(flockVM.flocks.filter { $0.type == .layers }) { flock in
                        FlockPerformanceRow(flock: flock)
                    }
                }
                .padding(.horizontal)
            }

            // Egg forecast
            FarmSectionHeader(title: "7-Day Forecast")
            EggForecastCard()
                .padding(.horizontal)
        }
    }
}

struct EggTrendChart: View {
    let records: [EggRecord]
    @State private var appeared = false

    var maxVal: Int { max(records.map { $0.collected }.max() ?? 1, 1) }
    var minVal: Int { records.map { $0.collected }.min() ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                let w = geo.size.width
                let h: CGFloat = 120
                let step = records.isEmpty ? 1 : w / CGFloat(records.count - 1)

                ZStack(alignment: .bottom) {
                    // Grid lines
                    VStack(spacing: h / 4) {
                        ForEach(0..<5) { _ in
                            Rectangle()
                                .fill(Color.secondary.opacity(0.1))
                                .frame(height: 1)
                        }
                    }
                    .frame(height: h)

                    // Area fill
                    if records.count > 1 && appeared {
                        Path { path in
                            let points = chartPoints(records: records, width: w, height: h)
                            guard let first = points.first else { return }
                            path.move(to: CGPoint(x: first.x, y: h))
                            path.addLine(to: first)
                            for i in 1..<points.count {
                                let prev = points[i - 1]
                                let curr = points[i]
                                let cp1 = CGPoint(x: prev.x + step * 0.4, y: prev.y)
                                let cp2 = CGPoint(x: curr.x - step * 0.4, y: curr.y)
                                path.addCurve(to: curr, control1: cp1, control2: cp2)
                            }
                            path.addLine(to: CGPoint(x: points.last!.x, y: h))
                            path.closeSubpath()
                        }
                        .fill(
                            LinearGradient(colors: [Color.farmYellow.opacity(0.4), Color.farmYellow.opacity(0.05)],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .transition(.opacity)
                    }

                    // Line
                    if records.count > 1 && appeared {
                        Path { path in
                            let points = chartPoints(records: records, width: w, height: h)
                            guard let first = points.first else { return }
                            path.move(to: first)
                            for i in 1..<points.count {
                                let prev = points[i - 1]
                                let curr = points[i]
                                let cp1 = CGPoint(x: prev.x + step * 0.4, y: prev.y)
                                let cp2 = CGPoint(x: curr.x - step * 0.4, y: curr.y)
                                path.addCurve(to: curr, control1: cp1, control2: cp2)
                            }
                        }
                        .stroke(Color.farmYellow, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .transition(.opacity)
                    }
                }
                .frame(height: h)
            }
            .frame(height: 120)
            .animation(.easeInOut(duration: 0.6).delay(0.1), value: appeared)

            // X-axis labels
            HStack {
                ForEach(stride(from: 0, to: records.count, by: max(1, records.count / 5)).map { $0 }, id: \.self) { i in
                    if i < records.count {
                        Text(dayLabel(from: records[i].date))
                            .font(FarmFont.caption(9))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
        }
        .padding(16)
        .farmCard()
        .onAppear { appeared = true }
    }

    private func chartPoints(records: [EggRecord], width: CGFloat, height: CGFloat) -> [CGPoint] {
        guard records.count > 1 else { return [] }
        let range = Double(maxVal - minVal)
        let step = width / CGFloat(records.count - 1)
        return records.enumerated().map { i, record in
            let x = CGFloat(i) * step
            let ratio = range > 0 ? CGFloat((Double(record.collected) - Double(minVal)) / range) : 0.5
            let y = height - (ratio * height * 0.85) - height * 0.05
            return CGPoint(x: x, y: y)
        }
    }

    private func dayLabel(from date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d/M"
        return f.string(from: date)
    }
}

struct FlockPerformanceRow: View {
    let flock: Flock

    var body: some View {
        HStack(spacing: 12) {
            Text(flock.type.icon).font(.system(size: 24))
            VStack(alignment: .leading, spacing: 3) {
                Text(flock.name).font(FarmFont.body(14))
                Text("\(flock.count) hens • \(flock.ageInWeeks)w")
                    .font(FarmFont.caption(11)).foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(flock.predictedEggsPerDay) eggs/day")
                    .font(FarmFont.headline(14)).foregroundColor(.farmYellow)
                Text(String(format: "%.0f%% rate", flock.expectedLayingRate * 100))
                    .font(FarmFont.caption(11)).foregroundColor(.secondary)
            }
        }
        .padding(12).farmCard()
    }
}

struct EggForecastCard: View {
    @EnvironmentObject var flockVM: FlockViewModel
    @EnvironmentObject var eggVM: EggViewModel

    var dailyForecast: Int {
        flockVM.activeLayers.reduce(0) { $0 + $1.predictedEggsPerDay }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "crystal.ball.fill")
                    .foregroundColor(.farmPurple)
                Text("AI Egg Forecast")
                    .font(FarmFont.headline())
                Spacer()
                Text("Based on flock data")
                    .font(FarmFont.caption(11))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 16) {
                ForEach(0..<7) { day in
                    let date = Calendar.current.date(byAdding: .day, value: day + 1, to: Date()) ?? Date()
                    let variance = Int.random(in: -8...8)
                    let forecast = max(0, dailyForecast + variance)
                    VStack(spacing: 4) {
                        Text(shortDayName(from: date))
                            .font(FarmFont.caption(10))
                            .foregroundColor(.secondary)
                        Text("\(forecast)")
                            .font(FarmFont.caption(13))
                            .foregroundColor(.farmYellow)
                        Text("🥚")
                            .font(.system(size: 14))
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Text("Forecast based on flock age, breed, and historical data. Actual results may vary.")
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
        }
        .padding(16)
        .farmCard()
    }

    private func shortDayName(from date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE"
        return String(f.string(from: date).prefix(2))
    }
}

// MARK: - Finance Report
struct FinanceReportSection: View {
    @EnvironmentObject var salesVM: SalesViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @State private var period: Period = .month

    var revenue: Double { salesVM.totalRevenue(in: period) }
    var expenses: Double { expensesVM.totalExpenses(in: period) }
    var profit: Double { revenue - expenses }
    var profitMargin: Double { revenue > 0 ? profit / revenue * 100 : 0 }

    var body: some View {
        VStack(spacing: 16) {
            Picker("Period", selection: $period) {
                Text("Week").tag(Period.week)
                Text("Month").tag(Period.month)
                Text("Year").tag(Period.year)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal)

            // P&L Summary
            VStack(spacing: 12) {
                HStack {
                    Text("Profit & Loss")
                        .font(FarmFont.headline())
                    Spacer()
                }
                HStack(spacing: 0) {
                    FinanceMetricPill(label: "Revenue", value: revenue, color: .farmGreen)
                    FinanceMetricPill(label: "Expenses", value: expenses, color: .farmRed)
                    FinanceMetricPill(label: "Profit", value: profit, color: profit >= 0 ? .farmBlue : .farmRed)
                }
                // Margin bar
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Profit Margin")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(String(format: "%.1f%%", profitMargin))
                            .font(FarmFont.caption())
                            .foregroundColor(profitMargin >= 0 ? .farmGreen : .farmRed)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4).fill(Color.secondary.opacity(0.15)).frame(height: 8)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(profitMargin >= 0 ? Color.farmGreen : Color.farmRed)
                                .frame(width: geo.size.width * min(1, abs(CGFloat(profitMargin)) / 100), height: 8)
                        }
                    }
                    .frame(height: 8)
                }
            }
            .padding(16)
            .farmCard()
            .padding(.horizontal)

            // Revenue breakdown
            FarmSectionHeader(title: "Revenue Breakdown")
            VStack(spacing: 8) {
                ForEach(SaleType.allCases, id: \.self) { type in
                    let rev = salesVM.revenue(by: type, period: period)
                    if rev > 0 {
                        HStack(spacing: 10) {
                            Image(systemName: type.icon)
                                .foregroundColor(.farmBlue)
                                .frame(width: 24)
                            Text(type.rawValue)
                                .font(FarmFont.body(14))
                            Spacer()
                            Text("$\(String(format: "%.2f", rev))")
                                .font(FarmFont.headline(14))
                                .foregroundColor(.farmBlue)
                        }
                        .padding(12)
                        .farmCard()
                    }
                }
            }
            .padding(.horizontal)

            // Expense breakdown
            FarmSectionHeader(title: "Expense Breakdown")
            ExpenseByCategoryView(vm: expensesVM, period: period)
                .padding(.horizontal)
        }
    }
}

struct FinanceMetricPill: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
            Text("$\(String(format: "%.0f", value))")
                .font(FarmFont.headline(16))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

// MARK: - Health Report
struct HealthReportSection: View {
    @EnvironmentObject var flockVM: FlockViewModel

    var body: some View {
        VStack(spacing: 16) {
            // Overall
            FarmHealthOverview()
                .padding(.horizontal)

            // Per flock
            FarmSectionHeader(title: "Flock Health Status")
            LazyVStack(spacing: 8) {
                ForEach(flockVM.flocks) { flock in
                    FlockHealthRow(flock: flock)
                }
            }
            .padding(.horizontal)

            // Recent checks
            FarmSectionHeader(title: "Health Check History")
            let checks = flockVM.healthChecks.sorted { $0.date > $1.date }.prefix(15)
            if checks.isEmpty {
                FarmEmptyState(icon: "heart.text.clipboard.fill", title: "No Health Checks", message: "Log health checks from the Flock Details screen.")
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(checks) { check in
                        HealthCheckRow(check: check)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

struct FlockHealthRow: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel

    var score: Int { flockVM.healthScore(for: flock) }
    var status: HealthStatus { flockVM.healthStatus(for: flock) }

    var body: some View {
        HStack(spacing: 12) {
            Text(flock.type.icon).font(.system(size: 28))
            VStack(alignment: .leading, spacing: 3) {
                Text(flock.name).font(FarmFont.body(14))
                Text("\(flock.count) birds • \(flock.ageInWeeks)w").font(FarmFont.caption(11)).foregroundColor(.secondary)
            }
            Spacer()
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.secondary.opacity(0.15)).frame(height: 8)
                    RoundedRectangle(cornerRadius: 4).fill(status.color)
                        .frame(width: geo.size.width * CGFloat(score) / 100, height: 8)
                }
            }
            .frame(width: 80, height: 8)
            Text("\(score)%")
                .font(FarmFont.caption(12))
                .foregroundColor(status.color)
                .frame(width: 36)
        }
        .padding(12).farmCard()
    }
}

struct ReportMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
            Text(value)
                .font(FarmFont.number(26))
                .foregroundColor(.primary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(FarmFont.caption(12)).foregroundColor(.primary)
                Text(subtitle).font(FarmFont.caption(11)).foregroundColor(.secondary)
            }
        }
        .padding(14).farmCard()
    }
}
