import SwiftUI
import Combine
import UserNotifications

// MARK: - Flock ViewModel
class FlockViewModel: ObservableObject {
    @Published var flocks: [Flock] = []
    @Published var healthChecks: [HealthCheck] = []
    @Published var diaryEntries: [DiaryEntry] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        flocks = pm.load([Flock].self, key: PersistenceManager.flockKey) ?? sampleFlocks()
        healthChecks = pm.load([HealthCheck].self, key: PersistenceManager.healthKey) ?? []
        diaryEntries = pm.load([DiaryEntry].self, key: PersistenceManager.diaryKey) ?? []
    }

    func save() {
        pm.save(flocks, key: PersistenceManager.flockKey)
        pm.save(healthChecks, key: PersistenceManager.healthKey)
        pm.save(diaryEntries, key: PersistenceManager.diaryKey)
    }

    func addFlock(_ flock: Flock) {
        flocks.append(flock)
        save()
    }

    func updateFlock(_ flock: Flock) {
        if let idx = flocks.firstIndex(where: { $0.id == flock.id }) {
            flocks[idx] = flock
            save()
        }
    }

    func deleteFlock(at offsets: IndexSet) {
        flocks.remove(atOffsets: offsets)
        save()
    }

    func deleteFlock(_ flock: Flock) {
        flocks.removeAll { $0.id == flock.id }
        save()
    }

    func addHealthCheck(_ check: HealthCheck) {
        healthChecks.append(check)
        save()
    }

    func addDiaryEntry(_ entry: DiaryEntry) {
        diaryEntries.append(entry)
        save()
    }

    func updateDiaryEntry(_ entry: DiaryEntry) {
        if let idx = diaryEntries.firstIndex(where: { $0.id == entry.id }) {
            diaryEntries[idx] = entry
            save()
        }
    }

    func healthScore(for flock: Flock) -> Int {
        let checks = healthChecks.filter { $0.flockId == flock.id }.sorted { $0.date > $1.date }
        return checks.first?.score ?? 75
    }

    func healthStatus(for flock: Flock) -> HealthStatus {
        let score = healthScore(for: flock)
        switch score {
        case 80...100: return .healthy
        case 50..<80: return .warning
        default: return .risk
        }
    }

    func overallFarmHealth() -> HealthStatus {
        guard !flocks.isEmpty else { return .unknown }
        let scores = flocks.map { healthScore(for: $0) }
        let avg = scores.reduce(0, +) / scores.count
        switch avg {
        case 80...100: return .healthy
        case 50..<80: return .warning
        default: return .risk
        }
    }

    var totalBirds: Int { flocks.filter { $0.isActive }.reduce(0) { $0 + $1.count } }
    var activeLayers: [Flock] { flocks.filter { $0.type == .layers && $0.isActive } }

    private func sampleFlocks() -> [Flock] {
        let cal = Calendar.current
        return [
            Flock(name: "Flock A", type: .layers, breed: "Lohmann Brown", count: 120,
                  birthDate: cal.date(byAdding: .weekOfYear, value: -34, to: Date()) ?? Date(),
                  location: "Coop A", notes: "Main laying flock"),
            Flock(name: "Flock B", type: .broilers, breed: "Ross 308", count: 200,
                  birthDate: cal.date(byAdding: .weekOfYear, value: -5, to: Date()) ?? Date(),
                  location: "Coop B", notes: "Current batch")
        ]
    }
}

// MARK: - Egg ViewModel
class EggViewModel: ObservableObject {
    @Published var records: [EggRecord] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        records = pm.load([EggRecord].self, key: PersistenceManager.eggKey) ?? sampleRecords()
    }

    func save() { pm.save(records, key: PersistenceManager.eggKey) }

    func addRecord(_ record: EggRecord) { records.append(record); save() }

    func updateRecord(_ record: EggRecord) {
        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records[idx] = record; save()
        }
    }

    func deleteRecord(_ record: EggRecord) { records.removeAll { $0.id == record.id }; save() }

    func todayRecord() -> EggRecord? {
        let today = Calendar.current.startOfDay(for: Date())
        return records.first { Calendar.current.startOfDay(for: $0.date) == today }
    }

    func totalCollectedThisWeek() -> Int {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return records.filter { $0.date >= start }.reduce(0) { $0 + $1.collected }
    }

    func totalCollectedThisMonth() -> Int {
        let start = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        return records.filter { $0.date >= start }.reduce(0) { $0 + $1.collected }
    }

    func last30Days() -> [EggRecord] {
        let start = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        return records.filter { $0.date >= start }.sorted { $0.date < $1.date }
    }

    var todayTotal: Int { todayRecord()?.collected ?? 0 }

    private func sampleRecords() -> [EggRecord] {
        (0..<14).map { i in
            let date = Calendar.current.date(byAdding: .day, value: -i, to: Date()) ?? Date()
            let base = Int.random(in: 90...115)
            return EggRecord(date: date, collected: base, broken: Int.random(in: 0...3), sold: Int.random(in: 0...20))
        }
    }
}

// MARK: - Feed ViewModel
class FeedViewModel: ObservableObject {
    @Published var stocks: [FeedStock] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        stocks = pm.load([FeedStock].self, key: PersistenceManager.feedKey) ?? sampleStocks()
    }

    func save() { pm.save(stocks, key: PersistenceManager.feedKey) }

    func addStock(_ stock: FeedStock) { stocks.append(stock); save() }

    func updateStock(_ stock: FeedStock) {
        if let idx = stocks.firstIndex(where: { $0.id == stock.id }) {
            stocks[idx] = stock; save()
        }
    }

    func deleteStock(_ stock: FeedStock) { stocks.removeAll { $0.id == stock.id }; save() }

    func consumeFeed(stockId: UUID, kg: Double) {
        if let idx = stocks.firstIndex(where: { $0.id == stockId }) {
            stocks[idx].quantityKg = max(0, stocks[idx].quantityKg - kg)
            save()
        }
    }

    func restockFeed(stockId: UUID, kg: Double) {
        if let idx = stocks.firstIndex(where: { $0.id == stockId }) {
            stocks[idx].quantityKg += kg
            stocks[idx].lastRestocked = Date()
            save()
        }
    }

    var lowStockItems: [FeedStock] { stocks.filter { $0.isLow } }
    var criticalStockItems: [FeedStock] { stocks.filter { $0.isCritical } }
    var totalFeedKg: Double { stocks.reduce(0) { $0 + $1.quantityKg } }

    private func sampleStocks() -> [FeedStock] {
        [
            FeedStock(name: "Layer Pellets", type: .layerPellet, quantityKg: 250, minimumKg: 50,
                      pricePerKg: 0.85, supplier: "AgriSupply Co.", lastRestocked: Date()),
            FeedStock(name: "Broiler Starter", type: .broilerStarter, quantityKg: 35, minimumKg: 40,
                      pricePerKg: 0.95, supplier: "FarmFeed Ltd.", lastRestocked: Date()),
            FeedStock(name: "Grain Mix", type: .grain, quantityKg: 150, minimumKg: 30,
                      pricePerKg: 0.60, supplier: "Local Mill", lastRestocked: Date())
        ]
    }
}

// MARK: - Calendar ViewModel
class FarmCalendarViewModel: ObservableObject {
    @Published var events: [FarmEvent] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        events = pm.load([FarmEvent].self, key: PersistenceManager.eventKey) ?? sampleEvents()
    }

    func save() { pm.save(events, key: PersistenceManager.eventKey) }

    func addEvent(_ event: FarmEvent, scheduleNotification: Bool = true) {
        var newEvent = event
        if scheduleNotification {
            let notifId = scheduleEventNotification(for: event)
            newEvent.notificationId = notifId
        }
        events.append(newEvent)
        save()
    }

    func updateEvent(_ event: FarmEvent) {
        if let idx = events.firstIndex(where: { $0.id == event.id }) {
            if !events[idx].notificationId.isEmpty {
                UNUserNotificationCenter.current().removePendingNotificationRequests(
                    withIdentifiers: [events[idx].notificationId])
            }
            var updated = event
            let notifId = scheduleEventNotification(for: event)
            updated.notificationId = notifId
            events[idx] = updated
            save()
        }
    }

    func deleteEvent(_ event: FarmEvent) {
        if !event.notificationId.isEmpty {
            UNUserNotificationCenter.current().removePendingNotificationRequests(
                withIdentifiers: [event.notificationId])
        }
        events.removeAll { $0.id == event.id }
        save()
    }

    func toggleComplete(_ event: FarmEvent) {
        if let idx = events.firstIndex(where: { $0.id == event.id }) {
            events[idx].isCompleted.toggle()
            save()
        }
    }

    func eventsFor(date: Date) -> [FarmEvent] {
        let cal = Calendar.current
        return events.filter { cal.isDate($0.date, inSameDayAs: date) }
    }

    var upcomingEvents: [FarmEvent] {
        events.filter { !$0.isCompleted && $0.date >= Date() }
            .sorted { $0.date < $1.date }
            .prefix(5)
            .map { $0 }
    }

    var overdueEvents: [FarmEvent] {
        events.filter { $0.isOverdue }.sorted { $0.date < $1.date }
    }

    @discardableResult
    private func scheduleEventNotification(for event: FarmEvent) -> String {
        let notifId = UUID().uuidString
        let content = UNMutableNotificationContent()
        content.title = "Farm Reminder: \(event.title)"
        content.body = event.notes.isEmpty ? event.type.rawValue : event.notes
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: event.date),
            repeats: false
        )
        let request = UNNotificationRequest(identifier: notifId, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
        return notifId
    }

    private func sampleEvents() -> [FarmEvent] {
        let cal = Calendar.current
        return [
            FarmEvent(title: "Vaccinate Flock A", type: .vaccination,
                      date: cal.date(byAdding: .day, value: 2, to: Date()) ?? Date()),
            FarmEvent(title: "Clean Coop B", type: .cleaning,
                      date: cal.date(byAdding: .day, value: 5, to: Date()) ?? Date()),
            FarmEvent(title: "Restock Layer Feed", type: .feedChange,
                      date: cal.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        ]
    }
}

// MARK: - Sales ViewModel
class SalesViewModel: ObservableObject {
    @Published var records: [SaleRecord] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        records = pm.load([SaleRecord].self, key: PersistenceManager.saleKey) ?? sampleSales()
    }

    func save() { pm.save(records, key: PersistenceManager.saleKey) }

    func addRecord(_ record: SaleRecord) { records.append(record); save() }

    func updateRecord(_ record: SaleRecord) {
        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records[idx] = record; save()
        }
    }

    func deleteRecord(_ record: SaleRecord) { records.removeAll { $0.id == record.id }; save() }

    func totalRevenue(in period: Period = .month) -> Double {
        records.filter { isIn(date: $0.date, period: period) }.reduce(0) { $0 + $1.total }
    }

    func revenue(by type: SaleType, period: Period = .month) -> Double {
        records.filter { $0.type == type && isIn(date: $0.date, period: period) }
            .reduce(0) { $0 + $1.total }
    }

    func last30DaysRevenue() -> [(Date, Double)] {
        let cal = Calendar.current
        return (0..<30).compactMap { offset -> (Date, Double)? in
            guard let date = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let day = cal.startOfDay(for: date)
            let total = records.filter { cal.startOfDay(for: $0.date) == day }.reduce(0) { $0 + $1.total }
            return (day, total)
        }.reversed()
    }

    private func isIn(date: Date, period: Period) -> Bool {
        let start: Date
        switch period {
        case .week: start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        case .month: start = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        case .year: start = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        }
        return date >= start
    }

    private func sampleSales() -> [SaleRecord] {
        (0..<10).map { i in
            let date = Calendar.current.date(byAdding: .day, value: -i * 3, to: Date()) ?? Date()
            return SaleRecord(date: date, type: .eggs, quantity: Double(Int.random(in: 30...120)),
                              unit: "dozen", pricePerUnit: 3.50, buyer: "Local Market")
        }
    }
}

enum Period { case week, month, year }

// MARK: - Expenses ViewModel
class ExpensesViewModel: ObservableObject {
    @Published var records: [ExpenseRecord] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        records = pm.load([ExpenseRecord].self, key: PersistenceManager.expenseKey) ?? sampleExpenses()
    }

    func save() { pm.save(records, key: PersistenceManager.expenseKey) }

    func addRecord(_ record: ExpenseRecord) { records.append(record); save() }

    func updateRecord(_ record: ExpenseRecord) {
        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records[idx] = record; save()
        }
    }

    func deleteRecord(_ record: ExpenseRecord) { records.removeAll { $0.id == record.id }; save() }

    func totalExpenses(in period: Period = .month) -> Double {
        let start: Date
        switch period {
        case .week: start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        case .month: start = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        case .year: start = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        }
        return records.filter { $0.date >= start }.reduce(0) { $0 + $1.amount }
    }

    func expensesByCategory(period: Period = .month) -> [(ExpenseCategory, Double)] {
        let start: Date
        switch period {
        case .week: start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        case .month: start = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        case .year: start = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        }
        let filtered = records.filter { $0.date >= start }
        return ExpenseCategory.allCases.map { cat in
            let total = filtered.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }
            return (cat, total)
        }.filter { $0.1 > 0 }
    }

    private func sampleExpenses() -> [ExpenseRecord] {
        [
            ExpenseRecord(date: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
                         category: .feed, amount: 212.50, description: "Layer Pellets 250kg", vendor: "AgriSupply"),
            ExpenseRecord(date: Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date(),
                         category: .medicine, amount: 45.00, description: "Newcastle vaccine", vendor: "VetCare"),
            ExpenseRecord(date: Calendar.current.date(byAdding: .day, value: -10, to: Date()) ?? Date(),
                         category: .utilities, amount: 78.00, description: "Electricity", vendor: "Power Co.")
        ]
    }
}

// MARK: - Farm Map ViewModel
class FarmMapViewModel: ObservableObject {
    @Published var zones: [FarmZone] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        zones = pm.load([FarmZone].self, key: PersistenceManager.zoneKey) ?? sampleZones()
    }

    func save() { pm.save(zones, key: PersistenceManager.zoneKey) }

    func addZone(_ zone: FarmZone) { zones.append(zone); save() }

    func updateZone(_ zone: FarmZone) {
        if let idx = zones.firstIndex(where: { $0.id == zone.id }) {
            zones[idx] = zone; save()
        }
    }

    func deleteZone(_ zone: FarmZone) { zones.removeAll { $0.id == zone.id }; save() }

    func moveZone(id: UUID, to position: CGPoint) {
        if let idx = zones.firstIndex(where: { $0.id == id }) {
            zones[idx].x = position.x
            zones[idx].y = position.y
            save()
        }
    }

    private func sampleZones() -> [FarmZone] {
        [
            FarmZone(name: "Coop A", type: .coop, x: 0.1, y: 0.1, width: 0.2, height: 0.15),
            FarmZone(name: "Coop B", type: .coop, x: 0.4, y: 0.1, width: 0.2, height: 0.15),
            FarmZone(name: "Free Range", type: .freeRange, x: 0.1, y: 0.35, width: 0.5, height: 0.3),
            FarmZone(name: "Feed Store", type: .feedStorage, x: 0.72, y: 0.1, width: 0.18, height: 0.12),
            FarmZone(name: "Incubator", type: .incubator, x: 0.72, y: 0.3, width: 0.18, height: 0.12)
        ]
    }
}

// MARK: - Photo Journal ViewModel
class PhotoJournalViewModel: ObservableObject {
    @Published var entries: [PhotoEntry] = []
    private let pm = PersistenceManager.shared

    init() { load() }

    func load() {
        entries = pm.load([PhotoEntry].self, key: PersistenceManager.photoKey) ?? []
    }

    func save() { pm.save(entries, key: PersistenceManager.photoKey) }

    func addEntry(_ entry: PhotoEntry) { entries.append(entry); save() }

    func deleteEntry(_ entry: PhotoEntry) { entries.removeAll { $0.id == entry.id }; save() }

    func entriesFor(category: PhotoCategory?) -> [PhotoEntry] {
        guard let category = category else { return entries.sorted { $0.date > $1.date } }
        return entries.filter { $0.category == category }.sorted { $0.date > $1.date }
    }
}
