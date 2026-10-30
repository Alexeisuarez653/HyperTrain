import Foundation

struct ExerciseProgressPoint: Equatable, Sendable {
    var sessionID: UUID
    var date: Date
    var maxWeightInKilograms: Double
    var totalVolumeInKilograms: Double
    var estimatedOneRepMaxInKilograms: Double?
}

struct CalendarDaySummary: Equatable, Identifiable, Sendable {
    var date: Date
    var workoutCount: Int
    var bodyWeightCount: Int

    var id: Date { date }
    var hasActivity: Bool { workoutCount > 0 || bodyWeightCount > 0 }
}

enum ProgressCalculator {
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
                guard let exercise = session.exercises.first(where: { $0.exerciseID == exerciseID }) else {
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

    static func calendarSummary(
        sessions: [WorkoutSession],
        bodyWeightRecords: [BodyWeightRecord],
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar = .current
    ) -> [CalendarDaySummary] {
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)
        guard start <= end else { return [] }

        var summaries: [Date: CalendarDaySummary] = [:]
        var day = start
        while day <= end {
            summaries[day] = CalendarDaySummary(date: day, workoutCount: 0, bodyWeightCount: 0)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }

        for session in sessions {
            let sessionDay = calendar.startOfDay(for: session.date)
            guard summaries[sessionDay] != nil else { continue }
            summaries[sessionDay]?.workoutCount += 1
        }
        for record in bodyWeightRecords {
            let recordDay = calendar.startOfDay(for: record.date)
            guard summaries[recordDay] != nil else { continue }
            summaries[recordDay]?.bodyWeightCount += 1
        }

        return summaries.values.sorted { $0.date < $1.date }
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
