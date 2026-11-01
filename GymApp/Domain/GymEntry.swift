import Foundation

enum EntryKind: String, Codable, CaseIterable {
    case exerciseLoad
    case bodyWeight
}

enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kilograms = "kg"
    case pounds = "lb"

    var id: String { rawValue }
}

struct GymEntry: Codable, Equatable, Identifiable {
    var id: UUID
    var kind: EntryKind
    var amount: Double
    var unit: WeightUnit
    var exerciseName: String?
    var date: Date

    init(
        id: UUID = UUID(),
        kind: EntryKind,
        amount: Double,
        unit: WeightUnit,
        exerciseName: String? = nil,
        date: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.amount = amount
        self.unit = unit
        self.exerciseName = exerciseName
        self.date = date
    }
}

struct GymBackup: Codable, Equatable {
    var schemaVersion: Int
    var entries: [GymEntry]

    init(schemaVersion: Int = 1, entries: [GymEntry] = []) {
        self.schemaVersion = schemaVersion
        self.entries = entries
    }
}
