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
        let baseline = ExerciseBaseline(
            exerciseID: newExercise.id,
            sets: [LoggedSet(setNumber: 1, weight: 80, repetitions: 8)]
        )

        try source.save(GymData(exercises: [sharedExercise, newExercise], exerciseBaselines: [baseline]))
        try destination.save(GymData(exercises: [sharedExercise]))

        let result = try destination.importBackup(source.exportBackup())

        XCTAssertEqual(result.totalInserted, 2)
        let loaded = try destination.load()
        XCTAssertEqual(loaded.exercises, [sharedExercise, newExercise])
        XCTAssertEqual(loaded.exerciseBaselines, [baseline])
    }

    func testLegacyDataWithoutBaselinesStillDecodes() throws {
        let legacyJSON = Data(#"{"schemaVersion":1,"exercises":[],"routines":[],"workoutSessions":[],"bodyWeightRecords":[]}"#.utf8)

        let data = try JSONDecoder.gymApp.decode(GymData.self, from: legacyJSON)

        XCTAssertTrue(data.exerciseBaselines.isEmpty)
    }

    func testBackupImportPreservesWeeklyMuscleGroupPlans() throws {
        let source = try SwiftDataGymRepository(inMemory: true)
        let destination = try SwiftDataGymRepository(inMemory: true)
        let exercise = ExerciseDefinition(name: "Weekly curl", muscleGroup: "Biceps")
        let plan = WeeklyMuscleGroupRoutine(
            weekStart: Date(timeIntervalSince1970: 1_700_000_000),
            group: .biceps,
            exerciseIDs: [exercise.id]
        )

        try source.save(GymData(exercises: [exercise], weeklyMuscleGroupRoutines: [plan]))
        try destination.save(GymData(exercises: [exercise]))

        _ = try destination.importBackup(source.exportBackup())

        XCTAssertEqual(try destination.load().weeklyMuscleGroupRoutines, [plan])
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
