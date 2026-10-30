import Foundation
import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

@MainActor
final class GymRepositoryTests: XCTestCase {
    func testSwiftDataRepositoryPersistsDomainSnapshot() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let exercise = ExerciseDefinition(name: "Squat", muscleGroup: "Legs", isDefault: true)
        let data = GymData(exercises: [exercise])

        try repository.save(data)

        XCTAssertEqual(try repository.load(), data)
    }

    func testBackupImportMergesNewRecordsByStableIdentifier() throws {
        let source = try SwiftDataGymRepository(inMemory: true)
        let destination = try SwiftDataGymRepository(inMemory: true)
        let sharedExercise = ExerciseDefinition(name: "Bench press")
        let newExercise = ExerciseDefinition(name: "Row")

        try source.save(GymData(exercises: [sharedExercise, newExercise]))
        try destination.save(GymData(exercises: [sharedExercise]))

        let result = try destination.importBackup(source.exportBackup())

        XCTAssertEqual(result.totalInserted, 1)
        XCTAssertEqual(try destination.load().exercises, [sharedExercise, newExercise])
    }

    func testUnsupportedSchemaVersionDoesNotOverwriteStoredData() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let existing = ExerciseDefinition(name: "Deadlift")
        try repository.save(GymData(exercises: [existing]))

        let unsupported = GymData(schemaVersion: 99, exercises: [ExerciseDefinition(name: "Press")])
        let data = try JSONEncoder.gymApp.encode(BackupDocument(data: unsupported))

        XCTAssertThrowsError(try repository.importBackup(data)) {
            XCTAssertEqual($0 as? GymRepositoryError, .unsupportedSchemaVersion(99))
        }
        XCTAssertEqual(try repository.load().exercises, [existing])
    }
}
