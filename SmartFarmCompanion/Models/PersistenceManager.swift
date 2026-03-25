import Foundation

class PersistenceManager {
    static let shared = PersistenceManager()
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? encoder.encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }
}

// MARK: - Keys
extension PersistenceManager {
    static let flockKey = "flocks_v1"
    static let eggKey = "egg_records_v1"
    static let feedKey = "feed_stocks_v1"
    static let eventKey = "farm_events_v1"
    static let saleKey = "sale_records_v1"
    static let expenseKey = "expense_records_v1"
    static let zoneKey = "farm_zones_v1"
    static let photoKey = "photo_entries_v1"
    static let diaryKey = "diary_entries_v1"
    static let healthKey = "health_checks_v1"
}
