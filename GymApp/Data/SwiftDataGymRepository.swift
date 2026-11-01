import Foundation
import SwiftData

@Model
final class GymDataSnapshot {
    @Attribute(.unique) var id: String
    var schemaVersion: Int
    var payload: Data

    init(id: String = "primary", schemaVersion: Int, payload: Data) {
        self.id = id
        self.schemaVersion = schemaVersion
        self.payload = payload
    }
}

@MainActor
final class SwiftDataGymRepository: GymRepository {
    private let container: ModelContainer
    private let context: ModelContext

    init(inMemory: Bool = false) throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        self.container = try ModelContainer(
            for: GymDataSnapshot.self,
            configurations: configuration
        )
        self.context = ModelContext(container)
    }

    init(container: ModelContainer) {
        self.container = container
        self.context = ModelContext(container)
    }

    func load() throws -> GymData {
        let snapshots = try context.fetch(FetchDescriptor<GymDataSnapshot>())
        guard let snapshot = snapshots.first else { return GymData() }

        guard snapshot.schemaVersion == GymData.currentSchemaVersion else {
            throw GymRepositoryError.unsupportedSchemaVersion(snapshot.schemaVersion)
        }

        do {
            return try JSONDecoder.gymApp.decode(GymData.self, from: snapshot.payload)
        } catch {
            throw GymRepositoryError.invalidData
        }
    }

    func save(_ data: GymData) throws {
        guard data.schemaVersion == GymData.currentSchemaVersion else {
            throw GymRepositoryError.unsupportedSchemaVersion(data.schemaVersion)
        }

        let payload: Data
        do {
            payload = try JSONEncoder.gymApp.encode(data)
        } catch {
            throw GymRepositoryError.invalidData
        }

        let snapshots = try context.fetch(FetchDescriptor<GymDataSnapshot>())
        if let snapshot = snapshots.first {
            snapshot.schemaVersion = data.schemaVersion
            snapshot.payload = payload
        } else {
            context.insert(GymDataSnapshot(schemaVersion: data.schemaVersion, payload: payload))
        }

        do {
            try context.save()
        } catch {
            throw GymRepositoryError.storageUnavailable
        }
    }
}
