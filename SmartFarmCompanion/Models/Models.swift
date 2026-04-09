import SwiftUI
import Foundation

// MARK: - Flock Model
struct Flock: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var type: FlockType
    var breed: String
    var count: Int
    var birthDate: Date
    var location: String
    var notes: String
    var isActive: Bool = true
    var createdAt: Date = Date()

    var ageInWeeks: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.weekOfYear], from: birthDate, to: Date())
        return max(0, components.weekOfYear ?? 0)
    }

    var ageInDays: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: birthDate, to: Date())
        return max(0, components.day ?? 0)
    }

    var expectedLayingRate: Double {
        guard type == .layers else { return 0 }
        let weeks = ageInWeeks
        switch weeks {
        case 0..<18: return 0
        case 18..<22: return 0.4
        case 22..<30: return 0.85
        case 30..<50: return 0.92
        case 50..<70: return 0.80
        case 70..<90: return 0.65
        default: return 0.45
        }
    }

    var predictedEggsPerDay: Int {
        Int(Double(count) * expectedLayingRate)
    }
}

enum FlockType: String, Codable, CaseIterable {
    case layers = "Layers"
    case broilers = "Broilers"
    case ducks = "Ducks"
    case turkeys = "Turkeys"
    case geese = "Geese"
    case mixed = "Mixed"

    var icon: String {
        switch self {
        case .layers: return "🐔"
        case .broilers: return "🐓"
        case .ducks: return "🦆"
        case .turkeys: return "🦃"
        case .geese: return "🪿"
        case .mixed: return "🐣"
        }
    }

    var sfIcon: String {
        switch self {
        case .layers: return "bird.fill"
        case .broilers: return "bird"
        case .ducks: return "drop.fill"
        case .turkeys: return "leaf.fill"
        case .geese: return "wind"
        case .mixed: return "sparkles"
        }
    }
}

// MARK: - Egg Record
struct EggRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var flockId: UUID?
    var collected: Int
    var broken: Int
    var sold: Int
    var notes: String = ""

    var remaining: Int { collected - broken - sold }
}

// MARK: - Feed Record
struct FeedStock: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var type: FeedType
    var quantityKg: Double
    var minimumKg: Double
    var pricePerKg: Double
    var supplier: String
    var lastRestocked: Date
    var notes: String = ""

    var isLow: Bool { quantityKg <= minimumKg }
    var isCritical: Bool { quantityKg <= minimumKg * 0.5 }
}

enum FeedType: String, Codable, CaseIterable {
    case layerPellet = "Layer Pellet"
    case broilerStarter = "Broiler Starter"
    case broilerFinisher = "Broiler Finisher"
    case grain = "Grain"
    case scratch = "Scratch Mix"
    case supplement = "Supplement"
    case grit = "Grit"

    var icon: String {
        switch self {
        case .layerPellet: return "circle.grid.3x3.fill"
        case .broilerStarter, .broilerFinisher: return "arrow.up.circle.fill"
        case .grain: return "leaf.fill"
        case .scratch: return "sparkle"
        case .supplement: return "cross.circle.fill"
        case .grit: return "oval.fill"
        }
    }
}

// MARK: - Health Status
enum HealthStatus: String, Codable, CaseIterable {
    case healthy = "Healthy"
    case warning = "Warning"
    case risk = "Risk"
    case unknown = "Unknown"

    var displayName: String { rawValue }

    var color: Color {
        switch self {
        case .healthy: return .farmGreen
        case .warning: return .farmYellow
        case .risk: return .farmRed
        case .unknown: return .gray
        }
    }

    var icon: String {
        switch self {
        case .healthy: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .risk: return "xmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }
}

// MARK: - Farm Event (Calendar)
struct FarmEvent: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var type: EventType
    var date: Date
    var flockId: UUID?
    var notes: String = ""
    var isCompleted: Bool = false
    var notificationId: String = ""

    var isOverdue: Bool { !isCompleted && date < Date() }
}

enum AppEvent {
    case initialize
    case trackingReceived([String: Any])
    case navigationReceived([String: Any])
    case validationSucceeded
    case validationFailed
    case attributionFetched([String: Any])
    case attributionFailed
    case endpointFetched(String)
    case endpointFailed
    case permissionGranted
    case permissionDenied
    case permissionDeferred
    case networkConnected
    case networkDisconnected
    case timeout
}

// MARK: - Permission State

struct PermissionState: Equatable {
    var isGranted: Bool
    var isDenied: Bool
    var lastAsked: Date?
    
    var canAsk: Bool {
        guard !isGranted && !isDenied else { return false }
        if let date = lastAsked {
            return Date().timeIntervalSince(date) / 86400 >= 3
        }
        return true
    }
    
    static var initial: PermissionState {
        PermissionState(isGranted: false, isDenied: false, lastAsked: nil)
    }
}

enum EventType: String, Codable, CaseIterable {
    case vaccination = "Vaccination"
    case cleaning = "Cleaning"
    case feedChange = "Feed Change"
    case relocation = "Relocation"
    case eggCollection = "Egg Collection"
    case veterinary = "Veterinary"
    case maintenance = "Maintenance"
    case other = "Other"

    var icon: String {
        switch self {
        case .vaccination: return "syringe.fill"
        case .cleaning: return "sparkles"
        case .feedChange: return "bag.fill"
        case .relocation: return "arrow.left.arrow.right"
        case .eggCollection: return "oval.fill"
        case .veterinary: return "cross.fill"
        case .maintenance: return "wrench.fill"
        case .other: return "star.fill"
        }
    }

    var color: Color {
        switch self {
        case .vaccination: return .farmBlue
        case .cleaning: return .farmGreen
        case .feedChange: return .farmBrown
        case .relocation: return .farmPurple
        case .eggCollection: return .farmYellow
        case .veterinary: return .farmRed
        case .maintenance: return .farmOrange
        case .other: return .gray
        }
    }
}

// MARK: - Sale Record
struct SaleRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var type: SaleType
    var quantity: Double
    var unit: String
    var pricePerUnit: Double
    var buyer: String
    var notes: String = ""
    var flockId: UUID?

    var total: Double { quantity * pricePerUnit }
}

enum SaleType: String, Codable, CaseIterable {
    case eggs = "Eggs"
    case meat = "Meat"
    case chicks = "Chicks"
    case manure = "Manure"
    case other = "Other"

    var icon: String {
        switch self {
        case .eggs: return "oval.fill"
        case .meat: return "flame.fill"
        case .chicks: return "bird.fill"
        case .manure: return "leaf.fill"
        case .other: return "dollarsign.circle.fill"
        }
    }
}

// MARK: - Expense Record
struct ExpenseRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var category: ExpenseCategory
    var amount: Double
    var description: String
    var vendor: String
    var notes: String = ""
}

enum ExpenseCategory: String, Codable, CaseIterable {
    case feed = "Feed"
    case medicine = "Medicine"
    case equipment = "Equipment"
    case utilities = "Utilities"
    case labor = "Labor"
    case transport = "Transport"
    case other = "Other"

    var icon: String {
        switch self {
        case .feed: return "bag.fill"
        case .medicine: return "cross.fill"
        case .equipment: return "wrench.fill"
        case .utilities: return "bolt.fill"
        case .labor: return "person.fill"
        case .transport: return "truck.box.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .feed: return .farmBrown
        case .medicine: return .farmRed
        case .equipment: return .farmBlue
        case .utilities: return .farmYellow
        case .labor: return .farmGreen
        case .transport: return .farmOrange
        case .other: return .gray
        }
    }
}

// MARK: - Farm Map Zone
struct FarmZone: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var type: ZoneType
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var notes: String = ""
    var flockId: UUID?

    var position: CGPoint { CGPoint(x: x, y: y) }
    var size: CGSize { CGSize(width: width, height: height) }
}

enum ZoneType: String, Codable, CaseIterable {
    case coop = "Coop"
    case freeRange = "Free Range"
    case incubator = "Incubator"
    case feedStorage = "Feed Storage"
    case greenhouse = "Greenhouse"
    case pond = "Pond"
    case other = "Other"

    var icon: String {
        switch self {
        case .coop: return "house.fill"
        case .freeRange: return "leaf.fill"
        case .incubator: return "flame.fill"
        case .feedStorage: return "archivebox.fill"
        case .greenhouse: return "sun.max.fill"
        case .pond: return "drop.fill"
        case .other: return "square.fill"
        }
    }

    var color: Color {
        switch self {
        case .coop: return .farmBrown
        case .freeRange: return .farmGreen
        case .incubator: return .farmOrange
        case .feedStorage: return .farmBrownLight
        case .greenhouse: return .farmYellow
        case .pond: return .farmBlue
        case .other: return .gray
        }
    }
}

// MARK: - Photo Journal Entry
struct PhotoEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var title: String
    var caption: String
    var category: PhotoCategory
    var flockId: UUID?
    var imageData: Data?
    var tags: [String] = []
}

enum PhotoCategory: String, Codable, CaseIterable {
    case bird = "Bird"
    case coop = "Coop"
    case equipment = "Equipment"
    case issue = "Issue"
    case progress = "Progress"
    case other = "Other"

    var icon: String {
        switch self {
        case .bird: return "bird.fill"
        case .coop: return "house.fill"
        case .equipment: return "wrench.fill"
        case .issue: return "exclamationmark.triangle.fill"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .other: return "photo.fill"
        }
    }
}

enum AppStateMain: Equatable {
    case idle
    case loading(LoadingContext)
    case validating(ValidationContext)
    case fetchingAttribution(AttributionContext)
    case fetchingEndpoint(EndpointContext)
    case awaitingPermission(PermissionContext)
    case ready(ReadyContext)
    case failed(FailureContext)
    case offline
    
    struct LoadingContext: Equatable {
        var tracking: [String: String]
        var navigation: [String: String]
        var hasStoredEndpoint: Bool
    }
    
    struct ValidationContext: Equatable {
        var tracking: [String: String]
    }
    
    struct AttributionContext: Equatable {
        var deviceID: String
        var navigation: [String: String]
    }
    
    struct EndpointContext: Equatable {
        var tracking: [String: String]
    }
    
    struct PermissionContext: Equatable {
        var endpoint: String
        var canAskPermission: Bool
    }
    
    struct ReadyContext: Equatable {
        var endpoint: String
        var permissionGranted: Bool
    }
    
    struct FailureContext: Equatable {
        var reason: String
    }
}

// MARK: - State Machine Events




// MARK: - Diary Entry
struct DiaryEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var weather: String
    var temperature: Double
    var mood: FarmerMood
    var tasks: [String]
    var eggsCollected: Int
    var feedUsedKg: Double
    var incidents: String
    var notes: String
}

enum FarmerMood: String, Codable, CaseIterable {
    case great = "Great"
    case good = "Good"
    case neutral = "Neutral"
    case challenging = "Challenging"
    case difficult = "Difficult"

    var emoji: String {
        switch self {
        case .great: return "😊"
        case .good: return "🙂"
        case .neutral: return "😐"
        case .challenging: return "😟"
        case .difficult: return "😣"
        }
    }
}

// MARK: - Health Check
struct HealthCheck: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var flockId: UUID
    var score: Int // 0-100
    var mortalityRate: Double
    var layingRate: Double
    var feedConsumptionNormal: Bool
    var behaviorNormal: Bool
    var featherCondition: FeatherCondition
    var notes: String

    var status: HealthStatus {
        switch score {
        case 80...100: return .healthy
        case 50..<80: return .warning
        default: return .risk
        }
    }
}

enum FeatherCondition: String, Codable, CaseIterable {
    case excellent = "Excellent"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
}
