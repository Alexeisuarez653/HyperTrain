import Foundation

struct BackupImportResult: Equatable, Sendable {
    var insertedExercises: Int
    var insertedRoutines: Int
    var insertedWorkoutSessions: Int
    var insertedBodyWeightRecords: Int
    var insertedExerciseBaselines: Int
    var insertedWeeklyMuscleGroupRoutines: Int

    var totalInserted: Int {
        insertedExercises + insertedRoutines + insertedWorkoutSessions + insertedBodyWeightRecords + insertedExerciseBaselines + insertedWeeklyMuscleGroupRoutines
    }
}

@MainActor
protocol GymRepository: AnyObject {
    func load() throws -> GymData
    func save(_ data: GymData) throws
    func exportBackup() throws -> Data
    @discardableResult
    func importBackup(_ data: Data) throws -> BackupImportResult
}

extension GymRepository {
    func exportBackup() throws -> Data {
        let encoder = JSONEncoder.gymApp
        return try encoder.encode(BackupDocument(data: load()))
    }

    @discardableResult
    func importBackup(_ data: Data) throws -> BackupImportResult {
        let document = try JSONDecoder.gymApp.decode(BackupDocument.self, from: data)
        guard document.data.schemaVersion == GymData.currentSchemaVersion else {
            throw GymRepositoryError.unsupportedSchemaVersion(document.data.schemaVersion)
        }

        var current = try load()
        let result = current.merging(document.data)
        try save(current)
        return result
    }
}

enum GymRepositoryError: Error, Equatable {
    case unsupportedSchemaVersion(Int)
    case invalidData
    case storageUnavailable
}

private extension GymData {
    mutating func merging(_ incoming: GymData) -> BackupImportResult {
        let existingExerciseIDs = Set(exercises.map(\.id))
        let existingRoutineIDs = Set(routines.map(\.id))
        let existingSessionIDs = Set(workoutSessions.map(\.id))
        let existingBodyWeightIDs = Set(bodyWeightRecords.map(\.id))
        let existingBaselineIDs = Set(exerciseBaselines.map(\.id))
        let existingWeeklyRoutineIDs = Set(weeklyMuscleGroupRoutines.map(\.id))

        let newExercises = incoming.exercises.filter { !existingExerciseIDs.contains($0.id) }
        let newRoutines = incoming.routines.filter { !existingRoutineIDs.contains($0.id) }
        let newSessions = incoming.workoutSessions.filter { !existingSessionIDs.contains($0.id) }
        let newBodyWeights = incoming.bodyWeightRecords.filter { !existingBodyWeightIDs.contains($0.id) }
        let newBaselines = incoming.exerciseBaselines.filter { !existingBaselineIDs.contains($0.id) }
        let newWeeklyRoutines = incoming.weeklyMuscleGroupRoutines.filter { !existingWeeklyRoutineIDs.contains($0.id) }

        exercises.append(contentsOf: newExercises)
        routines.append(contentsOf: newRoutines)
        workoutSessions.append(contentsOf: newSessions)
        bodyWeightRecords.append(contentsOf: newBodyWeights)
        exerciseBaselines.append(contentsOf: newBaselines)
        weeklyMuscleGroupRoutines.append(contentsOf: newWeeklyRoutines)

        return BackupImportResult(
            insertedExercises: newExercises.count,
            insertedRoutines: newRoutines.count,
            insertedWorkoutSessions: newSessions.count,
            insertedBodyWeightRecords: newBodyWeights.count,
            insertedExerciseBaselines: newBaselines.count,
            insertedWeeklyMuscleGroupRoutines: newWeeklyRoutines.count
        )
    }
}
