import Combine
import Foundation

struct DefaultExerciseCatalog {
    static let exercises: [ExerciseDefinition] = [
        // Legs
        ExerciseDefinition(name: "Back squat", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Front squat", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Goblet squat", muscleGroup: "Legs", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Hack squat", muscleGroup: "Legs", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Leg press", muscleGroup: "Legs", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Bulgarian split squat", muscleGroup: "Legs", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Walking lunge", muscleGroup: "Legs", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "Reverse lunge", muscleGroup: "Legs", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Romanian deadlift", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Stiff-leg deadlift", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Leg extension", muscleGroup: "Legs", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Lying leg curl", muscleGroup: "Legs", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Seated leg curl", muscleGroup: "Legs", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Hip thrust", muscleGroup: "Legs", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Standing calf raise", muscleGroup: "Legs", equipment: "Machine", isDefault: true),

        // Chest
        ExerciseDefinition(name: "Bench press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Incline bench press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Decline bench press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell bench press", muscleGroup: "Chest", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Incline dumbbell press", muscleGroup: "Chest", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Machine chest press", muscleGroup: "Chest", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Chest fly", muscleGroup: "Chest", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Cable crossover", muscleGroup: "Chest", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Pec deck", muscleGroup: "Chest", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Push-up", muscleGroup: "Chest", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "Dumbbell pullover", muscleGroup: "Chest", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Close-grip bench press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),

        // Back
        ExerciseDefinition(name: "Deadlift", muscleGroup: "Back", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Barbell row", muscleGroup: "Back", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell row", muscleGroup: "Back", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Seated cable row", muscleGroup: "Back", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Chest-supported row", muscleGroup: "Back", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Lat pulldown", muscleGroup: "Back", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Pull-up", muscleGroup: "Back", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "Chin-up", muscleGroup: "Back", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "Straight-arm pulldown", muscleGroup: "Back", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "T-bar row", muscleGroup: "Back", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Single-arm cable row", muscleGroup: "Back", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Back extension", muscleGroup: "Back", equipment: "Bodyweight", isDefault: true),

        // Shoulders
        ExerciseDefinition(name: "Overhead press", muscleGroup: "Chest", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Arnold press", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell shoulder press", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Lateral raise", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Cable lateral raise", muscleGroup: "Shoulders", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Front raise", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Rear delt fly", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Face pull", muscleGroup: "Shoulders", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Upright row", muscleGroup: "Shoulders", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Machine shoulder press", muscleGroup: "Shoulders", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Landmine press", muscleGroup: "Shoulders", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell shrug", muscleGroup: "Shoulders", equipment: "Dumbbell", isDefault: true),

        // Biceps
        ExerciseDefinition(name: "Barbell curl", muscleGroup: "Biceps", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell curl", muscleGroup: "Biceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Hammer curl", muscleGroup: "Biceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Incline dumbbell curl", muscleGroup: "Biceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Preacher curl", muscleGroup: "Biceps", equipment: "Machine", isDefault: true),
        ExerciseDefinition(name: "Cable curl", muscleGroup: "Biceps", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Concentration curl", muscleGroup: "Biceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Spider curl", muscleGroup: "Biceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Reverse curl", muscleGroup: "Biceps", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Bayesian curl", muscleGroup: "Biceps", equipment: "Cable", isDefault: true),

        // Triceps
        ExerciseDefinition(name: "Skull crusher", muscleGroup: "Triceps", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Triceps pushdown", muscleGroup: "Triceps", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Rope pushdown", muscleGroup: "Triceps", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Overhead triceps extension", muscleGroup: "Triceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Dumbbell kickback", muscleGroup: "Triceps", equipment: "Dumbbell", isDefault: true),
        ExerciseDefinition(name: "Dips", muscleGroup: "Triceps", equipment: "Bodyweight", isDefault: true),
        ExerciseDefinition(name: "JM press", muscleGroup: "Triceps", equipment: "Barbell", isDefault: true),
        ExerciseDefinition(name: "Cable cross-body extension", muscleGroup: "Triceps", equipment: "Cable", isDefault: true),
        ExerciseDefinition(name: "Single-arm pushdown", muscleGroup: "Triceps", equipment: "Cable", isDefault: true)
    ]
}

private struct EffortBaselineSeed {
    var name: String
    var category: String
    var sets: [(weight: Double, repetitions: Int)]
}

private enum EffortBaselineCatalog {
    static let seeds: [EffortBaselineSeed] = [
        EffortBaselineSeed(name: "Máquina de Abductor", category: "Legs", sets: [(150, 7), (150, 6)]),
        EffortBaselineSeed(name: "Leg curl", category: "Legs", sets: [(36, 7), (29, 7)]),
        EffortBaselineSeed(name: "Leg extension", category: "Legs", sets: [(90, 8)]),
        EffortBaselineSeed(name: "Hip thrust machine", category: "Legs", sets: [(170, 8)]),
        EffortBaselineSeed(name: "Press banca inclinado", category: "Chest", sets: [(20, 4), (17.5, 6)]),
        EffortBaselineSeed(name: "Shoulder press", category: "Chest", sets: [(29, 6), (23, 9)]),
        EffortBaselineSeed(name: "Cruces en polea baja", category: "Chest", sets: [(7.5, 6)]),
        EffortBaselineSeed(name: "Jalón al pecho", category: "Back", sets: [(165, 5), (143, 6)]),
        EffortBaselineSeed(name: "Pullover", category: "Back", sets: [(27.5, 8)]),
        EffortBaselineSeed(name: "Seated row", category: "Back", sets: [(55, 9), (55, 8)]),
        EffortBaselineSeed(name: "Remo apoyado", category: "Back", sets: [(40, 9)]),
        EffortBaselineSeed(name: "Skull Crushers", category: "Triceps", sets: [(12.5, 7)]),
        EffortBaselineSeed(name: "Copa de tríceps unilateral", category: "Triceps", sets: [(10, 9)]),
        EffortBaselineSeed(name: "Curl de Bíceps", category: "Biceps", sets: [(10, 9)]),
        EffortBaselineSeed(name: "Curl en polea trasera", category: "Biceps", sets: [(7.5, 8)]),
        EffortBaselineSeed(name: "Curl de Bíceps Martillo", category: "Biceps", sets: [(12.5, 9)])
    ]
}

@MainActor
final class WorkoutStore: ObservableObject {
    @Published internal(set) var data: GymData
    @Published internal(set) var activeSessionID: UUID?
    @Published private(set) var errorMessage: String?

    private let repository: GymRepository

    init(repository: GymRepository) throws {
        self.repository = repository
        self.data = try repository.load()
        self.activeSessionID = self.data.activeSessionID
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
        guard targetSets > 0, !exerciseIDs.isEmpty else { throw WorkoutStoreError.invalidRoutine }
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

    func addSet(sessionID: UUID, exerciseID: UUID) throws -> LoggedSet {
        guard let sessionIndex = data.workoutSessions.firstIndex(where: { $0.id == sessionID }),
              let exerciseIndex = data.workoutSessions[sessionIndex].exercises.firstIndex(where: { $0.exerciseID == exerciseID }) else {
            throw WorkoutStoreError.sessionSetNotFound
        }

        let nextSetNumber = (data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets.map(\.setNumber).max() ?? 0) + 1
        let newSet = LoggedSet(setNumber: nextSetNumber, weight: nil, repetitions: nil, completed: false)
        data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets.append(newSet)
        try persist()
        return newSet
    }

    func removeSet(sessionID: UUID, exerciseID: UUID, setNumber: Int) throws {
        guard let sessionIndex = data.workoutSessions.firstIndex(where: { $0.id == sessionID }),
              let exerciseIndex = data.workoutSessions[sessionIndex].exercises.firstIndex(where: { $0.exerciseID == exerciseID }) else {
            throw WorkoutStoreError.sessionSetNotFound
        }
        let sets = data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets
        guard let setIndex = sets.firstIndex(where: { $0.setNumber == setNumber }) else {
            throw WorkoutStoreError.sessionSetNotFound
        }
        guard sets.count > 1 else {
            throw WorkoutStoreError.minimumSetRequired
        }

        let previousData = data
        data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets.remove(at: setIndex)
        for index in data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets.indices {
            data.workoutSessions[sessionIndex].exercises[exerciseIndex].sets[index].setNumber = index + 1
        }
        do {
            try persist()
        } catch {
            data = previousData
            throw error
        }
    }

    func startWorkout(exerciseIDs: [UUID], date: Date = .now, targetSets: Int = 1) throws -> WorkoutSession {
        var selectedIDs: [UUID] = []
        for exerciseID in exerciseIDs where !selectedIDs.contains(exerciseID) {
            selectedIDs.append(exerciseID)
        }
        guard !selectedIDs.isEmpty,
              targetSets > 0,
              selectedIDs.allSatisfy({ id in data.exercises.contains(where: { $0.id == id }) }) else {
            throw WorkoutStoreError.invalidRoutine
        }

        let session = WorkoutSession(
            date: date,
            exercises: selectedIDs.map { exerciseID in
                WorkoutExerciseLog(
                    exerciseID: exerciseID,
                    sets: (1...targetSets).map { setNumber in
                        LoggedSet(setNumber: setNumber, weight: nil, repetitions: nil, completed: false)
                    }
                )
            }
        )
        data.workoutSessions.append(session)
        activeSessionID = session.id
        data.activeSessionID = session.id
        try persist()
        return session
    }

    func startWorkout(routineID: UUID, date: Date = .now) throws -> WorkoutSession {
        try startWorkout(routineID: routineID, exerciseIDs: nil, date: date)
    }

    func startWorkout(routineID: UUID, exerciseIDs: [UUID], date: Date = .now) throws -> WorkoutSession {
        try startWorkout(routineID: routineID, exerciseIDs: Optional(exerciseIDs), date: date)
    }

    private func startWorkout(routineID: UUID, exerciseIDs: [UUID]?, date: Date) throws -> WorkoutSession {
        guard let routine = data.routines.first(where: { $0.id == routineID }) else {
            throw WorkoutStoreError.routineNotFound
        }
        let routineExercises = routine.exercises.sorted { $0.order < $1.order }
        let selectedExercises: [RoutineExercise]
        if let exerciseIDs {
            let selectedIDs = Set(exerciseIDs)
            guard !selectedIDs.isEmpty,
                  selectedIDs.allSatisfy({ id in routineExercises.contains(where: { $0.exerciseID == id }) }) else {
                throw WorkoutStoreError.invalidRoutine
            }
            selectedExercises = routineExercises.filter { selectedIDs.contains($0.exerciseID) }
        } else {
            selectedExercises = routineExercises
        }

        let session = WorkoutSession(
            routineID: routine.id,
            date: date,
            exercises: selectedExercises.map { routineExercise in
                WorkoutExerciseLog(
                    exerciseID: routineExercise.exerciseID,
                    sets: (1...1).map { setNumber in
                        LoggedSet(setNumber: setNumber, weight: nil, repetitions: nil, completed: false)
                    }
                )
            }
        )
        data.workoutSessions.append(session)
        activeSessionID = session.id
        data.activeSessionID = session.id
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
        guard data.workoutSessions[index].exercises.contains(where: { exercise in
            exercise.sets.contains { $0.weight != nil && $0.repetitions != nil }
        }) else {
            throw WorkoutStoreError.noCompletedSets
        }

        for exerciseIndex in data.workoutSessions[index].exercises.indices {
            for setIndex in data.workoutSessions[index].exercises[exerciseIndex].sets.indices {
                let set = data.workoutSessions[index].exercises[exerciseIndex].sets[setIndex]
                if set.weight != nil && set.repetitions != nil {
                    data.workoutSessions[index].exercises[exerciseIndex].sets[setIndex].completed = true
                }
            }
        }
        data.workoutSessions[index].completedAt = completedAt
        if activeSessionID == sessionID {
            promoteNewestInProgressSession()
        }
        try persist()
    }

    func promoteNewestInProgressSession() {
        activeSessionID = inProgressSessions.first?.id
        data.activeSessionID = activeSessionID
    }

    func exportBackup() throws -> Data {
        try repository.exportBackup()
    }

    func importBackup(_ backupData: Data) throws {
        _ = try repository.importBackup(backupData)
        data = try repository.load()
        activeSessionID = data.activeSessionID
    }

    func recordBodyWeight(weight: Double, unit: WeightUnit = .kilograms, date: Date = .now) throws -> BodyWeightRecord {
        guard weight.isFinite, weight > 0 else { throw WorkoutStoreError.invalidBodyWeight }
        let record = BodyWeightRecord(weight: weight, unit: unit, date: date)
        data.bodyWeightRecords.append(record)
        try persist()
        return record
    }

    func saveExerciseBaseline(exerciseID: UUID, sets: [LoggedSet]) throws {
        guard data.exercises.contains(where: { $0.id == exerciseID }) else {
            throw WorkoutStoreError.exerciseNotFound
        }
        let validSets = sets.filter { $0.completed && $0.weight != nil && $0.repetitions != nil }
        guard !validSets.isEmpty else { throw WorkoutStoreError.invalidBaseline }

        if let index = data.exerciseBaselines.firstIndex(where: { $0.exerciseID == exerciseID }) {
            data.exerciseBaselines[index].sets = validSets.sorted { $0.setNumber < $1.setNumber }
        } else {
            data.exerciseBaselines.append(ExerciseBaseline(exerciseID: exerciseID, sets: validSets))
        }
        try persist()
    }

    private func seedDefaultsIfNeeded() {
        var changed = false
        for defaultExercise in DefaultExerciseCatalog.exercises where
            !data.exercises.contains(where: { $0.name.caseInsensitiveCompare(defaultExercise.name) == .orderedSame }) {
            data.exercises.append(defaultExercise)
            changed = true
        }

        for seed in EffortBaselineCatalog.seeds {
            let exercise: ExerciseDefinition
            if let existing = data.exercises.first(where: { $0.name.caseInsensitiveCompare(seed.name) == .orderedSame }) {
                exercise = existing
            } else {
                let created = ExerciseDefinition(name: seed.name, muscleGroup: seed.category, isDefault: false)
                data.exercises.append(created)
                exercise = created
                changed = true
            }

            guard !data.exerciseBaselines.contains(where: { $0.exerciseID == exercise.id }) else { continue }
            let sets = seed.sets.enumerated().map { index, value in
                LoggedSet(setNumber: index + 1, weight: value.weight, repetitions: value.repetitions)
            }
            data.exerciseBaselines.append(ExerciseBaseline(exerciseID: exercise.id, sets: sets))
            changed = true
        }

        guard changed else { return }
        do {
            try persist()
        } catch {
            errorMessage = "Unable to save the default exercise catalog."
        }
    }

    func persist() throws {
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
    case exerciseNotFound
    case invalidBaseline
    case invalidRoutineName
    case invalidRoutine
    case routineNotFound
    case sessionNotFound
    case workoutNotCompleted
    case workoutNotInProgress
    case sessionSetNotFound
    case invalidSet
    case incompleteSet
    case minimumSetRequired
    case noCompletedSets
    case invalidBodyWeight

    var userMessage: String {
        switch self {
        case .incompleteSet:
            return "Enter both weight and repetitions before completing a set."
        case .noCompletedSets:
            return "Enter at least one complete set before finishing the workout."
        case .invalidSet:
            return "Enter a valid non-negative weight and repetition count."
        case .minimumSetRequired:
            return String(localized: "At least one set must remain for each exercise.")
        case .workoutNotCompleted:
            return String(localized: "Only completed workouts can be deleted.")
        case .workoutNotInProgress:
            return String(localized: "Only in-progress workouts can be discarded.")
        default:
            return "The requested workout change could not be saved."
        }
    }
}
