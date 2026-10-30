import Combine
import Foundation

struct DefaultExerciseCatalog {
    static let exercises: [ExerciseDefinition] = [
        ExerciseDefinition(name: "Back squat", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Bench press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Deadlift", muscleGroup: "Back", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Overhead press", muscleGroup: "Shoulders", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Barbell row", muscleGroup: "Back", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Pull-up", muscleGroup: "Back", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "Romanian deadlift", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Leg press", muscleGroup: "Legs", equipment: "Machine", isDefault: true)
    ]
}

@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var data: GymData
    @Published private(set) var activeSessionID: UUID?
    @Published private(set) var errorMessage: String?

    private let repository: GymRepository

    init(repository: GymRepository) throws {
        self.repository = repository
        self.data = try repository.load()
        seedDefaultsIfNeeded()
    }

    func createExercise(
        name: String,
        muscleGroup: String? = nil,
        equipment: String? = nil,
        preferredUnit: WeightUnit? = nil
    ) throws -> ExerciseDefinition {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw WorkoutStoreError.invalidExerciseName }
        guard !data.exercises.contains(where: { $0.name.caseInsensitiveCompare(trimmedName) == .orderedSame }) else {
            throw WorkoutStoreError.duplicateExercise
        }

        let exercise = ExerciseDefinition(
            name: trimmedName,
            muscleGroup: muscleGroup,
            equipment: equipment,
            preferredUnit: preferredUnit
        )
        data.exercises.append(exercise)
        try persist()
        return exercise
    }

    func createRoutine(name: String, exerciseIDs: [UUID], targetSets: Int = 3, targetRepetitions: Int? = 8) throws -> Routine {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw WorkoutStoreError.invalidRoutineName }
        guard targetSets > 0 else { throw WorkoutStoreError.invalidRoutine }
        guard exerciseIDs.allSatisfy({ exerciseID in
            data.exercises.contains(where: { $0.id == exerciseID })
        }) else {
            throw WorkoutStoreError.invalidRoutine
        }

        let routineExercises = exerciseIDs.enumerated().map { index, exerciseID in
            RoutineExercise(
                exerciseID: exerciseID,
                order: index,
                targetSets: targetSets,
                targetRepetitions: targetRepetitions
            )
        }
        let routine = Routine(name: trimmedName, exercises: routineExercises)
        data.routines.append(routine)
        try persist()
        return routine
    }

    func startWorkout(routineID: UUID, date: Date = .now) throws -> WorkoutSession {
        guard let routine = data.routines.first(where: { $0.id == routineID }) else {
            throw WorkoutStoreError.routineNotFound
        }

        let session = WorkoutSession(
            routineID: routine.id,
            date: date,
            exercises: routine.exercises.sorted { $0.order < $1.order }.map { routineExercise in
                WorkoutExerciseLog(
                    exerciseID: routineExercise.exerciseID,
                    sets: (1...routineExercise.targetSets).map { setNumber in
                        LoggedSet(setNumber: setNumber, weight: nil, repetitions: nil, completed: false)
                    }
                )
            }
        )
        data.workoutSessions.append(session)
        activeSessionID = session.id
        try persist()
        return session
    }

    func updateSet(
        sessionID: UUID,
        exerciseID: UUID,
        setNumber: Int,
        weight: Double?,
        repetitions: Int?,
        completed: Bool
    ) throws {
        guard let sessionIndex = data.workoutSessions.firstIndex(where: { $0.id == sessionID }),
              let exerciseIndex = data.workoutSessions[sessionIndex].exercises.firstIndex(where: { $0.exerciseID == exerciseID }),
              let setIndex = data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets.firstIndex(where: { $0.setNumber == setNumber }) else {
            throw WorkoutStoreError.sessionSetNotFound
        }

        if let weight, (!weight.isFinite || weight < 0) { throw WorkoutStoreError.invalidSet }
        if let repetitions, repetitions < 0 { throw WorkoutStoreError.invalidSet }
        if completed && (weight == nil || repetitions == nil) { throw WorkoutStoreError.incompleteSet }

        data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets[setIndex].weight = weight
        data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets[setIndex].repetitions = repetitions
        data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets[setIndex].completed = completed
        try persist()
    }

    func updateSessionDate(sessionID: UUID, date: Date) throws {
        guard let index = data.workoutSessions.firstIndex(where: { $0.id == sessionID }) else {
            throw WorkoutStoreError.sessionNotFound
        }
        data.workoutSessions[index].date = date
        try persist()
    }

    func finishWorkout(sessionID: UUID, completedAt: Date = .now) throws {
        guard let index = data.workoutSessions.firstIndex(where: { $0.id == sessionID }) else {
            throw WorkoutStoreError.sessionNotFound
        }
        data.workoutSessions[index].completedAt = completedAt
        if activeSessionID == sessionID { activeSessionID = nil }
        try persist()
    }

    func exportBackup() throws -> Data {
        try repository.exportBackup()
    }

    func importBackup(_ backupData: Data) throws {
        _ = try repository.importBackup(backupData)
        data = try repository.load()
    }

    func recordBodyWeight(weight: Double, unit: WeightUnit = .kilograms, date: Date = .now) throws -> BodyWeightRecord {
        guard weight.isFinite, weight > 0 else { throw WorkoutStoreError.invalidBodyWeight }
        let record = BodyWeightRecord(weight: weight, unit: unit, date: date)
        data.bodyWeightRecords.append(record)
        try persist()
        return record
    }

    func progress(for exerciseID: UUID, calendar: Calendar = .current) -> [ExerciseProgressPoint] {
        ProgressCalculator.exerciseProgress(
            sessions: data.workoutSessions,
            exerciseID: exerciseID,
            calendar: calendar
        )
    }

    func calendarSummary(from startDate: Date, through endDate: Date, calendar: Calendar = .current) -> [CalendarDaySummary] {
        ProgressCalculator.calendarSummary(
            sessions: data.workoutSessions,
            bodyWeightRecords: data.bodyWeightRecords,
            from: startDate,
            through: endDate,
            calendar: calendar
        )
    }

    func previousSession(for exerciseID: UUID, before currentSession: WorkoutSession) -> WorkoutSession? {
        data.workoutSessions
            .filter { session in
                guard session.id != currentSession.id,
                      session.exercises.contains(where: { $0.exerciseID == exerciseID }),
                      let exercise = session.exercises.first(where: { $0.exerciseID == exerciseID }) else {
                    return false
                }

                let hasCompletedSet = exercise.sets.contains {
                    $0.completed && $0.weight != nil && $0.repetitions != nil
                }
                guard hasCompletedSet else { return false }

                return session.date < currentSession.date ||
                    (session.date == currentSession.date && session.startedAt < currentSession.startedAt)
            }
            .max {
                if $0.date != $1.date { return $0.date < $1.date }
                return $0.startedAt < $1.startedAt
            }
    }

    func exerciseHistory(for exerciseID: UUID) -> [WorkoutExerciseHistoryPoint] {
        data.workoutSessions
            .sorted { $0.date < $1.date }
            .compactMap { session in
                guard let exercise = session.exercises.first(where: { $0.exerciseID == exerciseID }) else { return nil }
                let completedSets = exercise.sets.filter { $0.completed && $0.weight != nil && $0.repetitions != nil }
                guard !completedSets.isEmpty else { return nil }
                return WorkoutExerciseHistoryPoint(
                    sessionID: session.id,
                    date: session.date,
                    sets: completedSets
                )
            }
    }

    private func seedDefaultsIfNeeded() {
        guard data.exercises.isEmpty else { return }
        data.exercises = DefaultExerciseCatalog.exercises
        do {
            try persist()
        } catch {
            errorMessage = "Unable to save the default exercise catalog."
        }
    }

    private func persist() throws {
        do {
            try repository.save(data)
            errorMessage = nil
        } catch {
            errorMessage = "Unable to save your workout data."
            throw error
        }
    }
}

struct WorkoutExerciseHistoryPoint: Equatable, Sendable {
    var sessionID: UUID
    var date: Date
    var sets: [LoggedSet]
}

enum WorkoutStoreError: Error, Equatable {
    case invalidExerciseName
    case duplicateExercise
    case invalidRoutineName
    case invalidRoutine
    case routineNotFound
    case sessionNotFound
    case sessionSetNotFound
    case invalidSet
    case incompleteSet
    case invalidBodyWeight
}
