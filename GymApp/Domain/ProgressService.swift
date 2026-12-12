import Foundation

struct ExerciseProgressPoint: Equatable, Sendable {
    var sessionID: UUID
    var date: Date
    var maxWeightInKilograms: Double
    var totalVolumeInKilograms: Double
    var estimatedOneRepMaxInKilograms: Double?
}

struct WorkoutSessionSummary: Equatable, Sendable {
    var completedExerciseCount: Int
    var completedSetCount: Int
    var totalVolumeInKilograms: Double

    static let empty = WorkoutSessionSummary(
        completedExerciseCount: 0,
        completedSetCount: 0,
        totalVolumeInKilograms: 0
    )
}

enum TrainingMuscleGroup: String, CaseIterable, Codable, Identifiable, Sendable {
    case legs
    case chest
    case back
    case shoulders
    case biceps
    case triceps

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .legs: "Pierna"
        case .chest: "Pecho"
        case .back: "Espalda"
        case .shoulders: "Hombro"
        case .biceps: "Bíceps"
        case .triceps: "Tríceps"
        }
    }

    func matches(_ exercise: ExerciseDefinition) -> Bool {
        let name = exercise.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let isShoulderExercise = name.contains("shoulder press") || name.contains("overhead press")
        if isShoulderExercise { return self == .shoulders }

        let category = (exercise.muscleGroup ?? "")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        switch self {
        case .legs: return ["leg", "legs", "pierna", "piernas"].contains(category)
        case .chest: return ["chest", "pecho", "pecs"].contains(category)
        case .back: return ["back", "espalda"].contains(category)
        case .shoulders: return ["shoulder", "shoulders", "hombro", "hombros"].contains(category)
        case .biceps: return ["bicep", "biceps", "bíceps", "biceps"].contains(category)
        case .triceps: return ["tricep", "triceps", "tríceps"].contains(category)
        }
    }

    func sessions(
        in allSessions: [WorkoutSession],
        exercises: [ExerciseDefinition],
        weekContaining date: Date,
        calendar: Calendar = .current
    ) -> [WorkoutSession] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        let exerciseIDs = Set(exercises.filter(matches).map(\.id))
        return allSessions
            .filter { session in
                session.completedAt != nil && session.date >= interval.start && session.date < interval.end &&
                session.exercises.contains { log in
                    exerciseIDs.contains(log.exerciseID) && log.sets.contains {
                        $0.completed && $0.weight != nil && $0.repetitions != nil
                    }
                }
            }
            .sorted { $0.date > $1.date }
    }

    func weeklyWorkoutCount(
        sessions allSessions: [WorkoutSession],
        exercises: [ExerciseDefinition],
        weekContaining date: Date,
        calendar: Calendar = .current
    ) -> Int {
        self.sessions(in: allSessions, exercises: exercises, weekContaining: date, calendar: calendar).count
    }
}

enum ProgressCalculator {
    static func workoutSessionSummary(for session: WorkoutSession) -> WorkoutSessionSummary {
        var completedExerciseIDs = Set<UUID>()
        var completedSetCount = 0
        var totalVolumeInKilograms = 0.0

        for exercise in session.exercises {
            for set in exercise.sets where set.completed {
                guard let weight = set.weight, let repetitions = set.repetitions else { continue }
                completedExerciseIDs.insert(exercise.exerciseID)
                completedSetCount += 1
                totalVolumeInKilograms += weight.inKilograms(from: set.unit) * Double(repetitions)
            }
        }

        return WorkoutSessionSummary(
            completedExerciseCount: completedExerciseIDs.count,
            completedSetCount: completedSetCount,
            totalVolumeInKilograms: totalVolumeInKilograms
        )
    }

    static func estimatedOneRepMax(weight: Double?, repetitions: Int?) -> Double? {
        guard let weight, let repetitions,
              weight > 0, weight.isFinite,
              repetitions >= 1, repetitions <= 10 else {
            return nil
        }
        return weight * (1 + Double(repetitions) / 30)
    }

    static func exerciseProgress(
        sessions: [WorkoutSession],
        exerciseID: UUID,
        calendar: Calendar = .current
    ) -> [ExerciseProgressPoint] {
        sessions
            .sorted { $0.date < $1.date }
            .compactMap { session in
                guard session.completedAt != nil,
                      let exercise = session.exercises.first(where: { $0.exerciseID == exerciseID }) else {
                    return nil
                }
                let completedSets = exercise.sets.filter { set in
                    set.completed && set.weight != nil && set.repetitions != nil
                }
                guard !completedSets.isEmpty else { return nil }

                let normalizedWeights = completedSets.compactMap { set -> (weight: Double, repetitions: Int)? in
                    guard let weight = set.weight, let repetitions = set.repetitions else { return nil }
                    return (weight: weight.inKilograms(from: set.unit), repetitions: repetitions)
                }
                guard !normalizedWeights.isEmpty else { return nil }

                let maxWeight = normalizedWeights.map(\.weight).max() ?? 0
                let volume = normalizedWeights.reduce(0) { partial, set in
                    partial + set.weight * Double(set.repetitions)
                }
                let estimatedMax = normalizedWeights
                    .compactMap { estimatedOneRepMax(weight: $0.weight, repetitions: $0.repetitions) }
                    .max()

                return ExerciseProgressPoint(
                    sessionID: session.id,
                    date: calendar.startOfDay(for: session.date),
                    maxWeightInKilograms: maxWeight,
                    totalVolumeInKilograms: volume,
                    estimatedOneRepMaxInKilograms: estimatedMax
                )
            }
    }

}

private extension Double {
    func inKilograms(from unit: WeightUnit) -> Double {
        switch unit {
        case .kilograms:
            return self
        case .pounds:
            return self * 0.45359237
        }
    }
}
