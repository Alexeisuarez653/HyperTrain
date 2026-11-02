import Foundation

struct ExerciseDefinition: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var muscleGroup: String?
    var equipment: String?
    var isDefault: Bool
    var preferredUnit: WeightUnit?

    init(
        id: UUID = UUID(),
        name: String,
        muscleGroup: String? = nil,
        equipment: String? = nil,
        isDefault: Bool = false,
        preferredUnit: WeightUnit? = nil
    ) {
        self.id = id
        self.name = name
        self.muscleGroup = muscleGroup
        self.equipment = equipment
        self.isDefault = isDefault
        self.preferredUnit = preferredUnit
    }
}

struct RoutineExercise: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var exerciseID: UUID
    var order: Int
    var targetSets: Int
    var targetRepetitions: Int?

    init(
        id: UUID = UUID(),
        exerciseID: UUID,
        order: Int,
        targetSets: Int = 3,
        targetRepetitions: Int? = 8
    ) {
        self.id = id
        self.exerciseID = exerciseID
        self.order = order
        self.targetSets = targetSets
        self.targetRepetitions = targetRepetitions
    }
}

struct Routine: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var exercises: [RoutineExercise]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        exercises: [RoutineExercise] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.exercises = exercises.sorted { $0.order < $1.order }
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

struct LoggedSet: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var setNumber: Int
    var weight: Double?
    var unit: WeightUnit
    var repetitions: Int?
    var completed: Bool

    init(
        id: UUID = UUID(),
        setNumber: Int,
        weight: Double?,
        unit: WeightUnit = .kilograms,
        repetitions: Int?,
        completed: Bool = true
    ) {
        self.id = id
        self.setNumber = setNumber
        self.weight = weight
        self.unit = unit
        self.repetitions = repetitions
        self.completed = completed
    }
}

struct WorkoutExerciseLog: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var exerciseID: UUID
    var sets: [LoggedSet]

    init(id: UUID = UUID(), exerciseID: UUID, sets: [LoggedSet] = []) {
        self.id = id
        self.exerciseID = exerciseID
        self.sets = sets.sorted { $0.setNumber < $1.setNumber }
    }
}

struct ExerciseBaseline: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var exerciseID: UUID
    var sets: [LoggedSet]

    init(id: UUID = UUID(), exerciseID: UUID, sets: [LoggedSet] = []) {
        self.id = id
        self.exerciseID = exerciseID
        self.sets = sets.sorted { $0.setNumber < $1.setNumber }
    }
}

struct WorkoutSession: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var routineID: UUID?
    var date: Date
    var startedAt: Date
    var completedAt: Date?
    var exercises: [WorkoutExerciseLog]

    init(
        id: UUID = UUID(),
        routineID: UUID? = nil,
        date: Date = .now,
        startedAt: Date = .now,
        completedAt: Date? = nil,
        exercises: [WorkoutExerciseLog] = []
    ) {
        self.id = id
        self.routineID = routineID
        self.date = date
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.exercises = exercises
    }
}

struct BodyWeightRecord: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var weight: Double
    var unit: WeightUnit
    var date: Date

    init(id: UUID = UUID(), weight: Double, unit: WeightUnit = .kilograms, date: Date = .now) {
        self.id = id
        self.weight = weight
        self.unit = unit
        self.date = date
    }
}

struct WeeklyMuscleGroupRoutine: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var weekStart: Date
    var group: TrainingMuscleGroup
    var exerciseIDs: [UUID]

    init(
        id: UUID = UUID(),
        weekStart: Date,
        group: TrainingMuscleGroup,
        exerciseIDs: [UUID] = []
    ) {
        self.id = id
        self.weekStart = weekStart
        self.group = group
        var uniqueIDs: [UUID] = []
        for exerciseID in exerciseIDs where !uniqueIDs.contains(exerciseID) {
            uniqueIDs.append(exerciseID)
        }
        self.exerciseIDs = uniqueIDs
    }
}

struct GymData: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var exercises: [ExerciseDefinition]
    var routines: [Routine]
    var weeklyMuscleGroupRoutines: [WeeklyMuscleGroupRoutine]
    var workoutSessions: [WorkoutSession]
    var bodyWeightRecords: [BodyWeightRecord]
    var exerciseBaselines: [ExerciseBaseline]
    var activeSessionID: UUID?

    init(
        schemaVersion: Int = GymData.currentSchemaVersion,
        exercises: [ExerciseDefinition] = [],
        routines: [Routine] = [],
        weeklyMuscleGroupRoutines: [WeeklyMuscleGroupRoutine] = [],
        workoutSessions: [WorkoutSession] = [],
        bodyWeightRecords: [BodyWeightRecord] = [],
        exerciseBaselines: [ExerciseBaseline] = [],
        activeSessionID: UUID? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.exercises = exercises
        self.routines = routines
        self.weeklyMuscleGroupRoutines = weeklyMuscleGroupRoutines
        self.workoutSessions = workoutSessions
        self.bodyWeightRecords = bodyWeightRecords
        self.exerciseBaselines = exerciseBaselines
        self.activeSessionID = activeSessionID
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case exercises
        case routines
        case weeklyMuscleGroupRoutines
        case workoutSessions
        case bodyWeightRecords
        case exerciseBaselines
        case activeSessionID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        exercises = try container.decode([ExerciseDefinition].self, forKey: .exercises)
        routines = try container.decode([Routine].self, forKey: .routines)
        weeklyMuscleGroupRoutines = try container.decodeIfPresent([WeeklyMuscleGroupRoutine].self, forKey: .weeklyMuscleGroupRoutines) ?? []
        workoutSessions = try container.decode([WorkoutSession].self, forKey: .workoutSessions)
        bodyWeightRecords = try container.decode([BodyWeightRecord].self, forKey: .bodyWeightRecords)
        exerciseBaselines = try container.decodeIfPresent([ExerciseBaseline].self, forKey: .exerciseBaselines) ?? []

        if container.contains(.activeSessionID) {
            let decodedActiveSessionID = try container.decodeIfPresent(UUID.self, forKey: .activeSessionID)
            activeSessionID = decodedActiveSessionID.flatMap { id in
                workoutSessions.contains(where: { $0.id == id && $0.completedAt == nil }) ? id : nil
            }
        } else {
            activeSessionID = workoutSessions.last(where: { $0.completedAt == nil })?.id
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(exercises, forKey: .exercises)
        try container.encode(routines, forKey: .routines)
        try container.encode(weeklyMuscleGroupRoutines, forKey: .weeklyMuscleGroupRoutines)
        try container.encode(workoutSessions, forKey: .workoutSessions)
        try container.encode(bodyWeightRecords, forKey: .bodyWeightRecords)
        try container.encode(exerciseBaselines, forKey: .exerciseBaselines)
        if let activeSessionID {
            try container.encode(activeSessionID, forKey: .activeSessionID)
        } else {
            try container.encodeNil(forKey: .activeSessionID)
        }
    }
}
