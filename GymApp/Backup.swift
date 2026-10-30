import Foundation

struct BackupDocument: Codable, Equatable, Sendable {
    var schemaVersion: Int
    var exportedAt: Date
    var data: GymData

    init(data: GymData, exportedAt: Date = .now) {
        self.schemaVersion = data.schemaVersion
        self.exportedAt = exportedAt
        self.data = data
    }
}

extension JSONEncoder {
    static var gymApp: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var gymApp: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
