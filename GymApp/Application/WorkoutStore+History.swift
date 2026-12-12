import Foundation

extension WorkoutStore {
    var inProgressSessions: [WorkoutSession] {
        Array(data.workoutSessions.filter { $0.completedAt == nil }.reversed())
    }

    func inProgressSession(
        for group: TrainingMuscleGroup,
        weekContaining date: Date,
        calendar: Calendar = .current
    ) -> WorkoutSession? {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return nil }
        let exerciseIDs = Set(data.exercises.filter(group.matches).map(\.id))
        return inProgressSessions.first { session in
            session.date >= interval.start && session.date < interval.end &&
            session.exercises.contains { exerciseIDs.contains($0.exerciseID) }
        }
    }

    func progress(for exerciseID: UUID, calendar: Calendar = .current) -> [ExerciseProgressPoint] {
        ProgressCalculator.exerciseProgress(
            sessions: data.workoutSessions,
            exerciseID: exerciseID,
            calendar: calendar
        )
    }

    func calendarSummary(
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar = .current
    ) -> [CalendarDaySummary] {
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
                      session.completedAt != nil,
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

    func previousSets(for exerciseID: UUID, before currentSession: WorkoutSession) -> [LoggedSet]? {
        guard let previous = previousSession(for: exerciseID, before: currentSession),
              let exercise = previous.exercises.first(where: { $0.exerciseID == exerciseID }) else {
            return nil
        }
        return exercise.sets.filter { $0.completed && $0.weight != nil && $0.repetitions != nil }
    }

    func maximumRecordedLoad(for exerciseID: UUID, in unit: WeightUnit = .kilograms) -> Double? {
        data.workoutSessions
            .filter { $0.completedAt != nil }
            .flatMap { session in
                session.exercises
                    .filter { $0.exerciseID == exerciseID }
                    .flatMap(\.sets)
            }
            .filter { $0.completed && $0.weight != nil && $0.repetitions != nil }
            .compactMap { set -> Double? in
                guard let weight = set.weight, weight.isFinite else { return nil }
                return convertedWeight(weight, from: set.unit, to: unit)
            }
            .max()
    }

    func convertedWeight(_ weight: Double, from source: WeightUnit, to target: WeightUnit) -> Double {
        guard source != target else { return weight }
        let kilograms = source == .kilograms ? weight : weight / 2.2046226218
        return target == .kilograms ? kilograms : kilograms * 2.2046226218
    }

    func exerciseHistory(for exerciseID: UUID) -> [WorkoutExerciseHistoryPoint] {
        data.workoutSessions
            .sorted { $0.date < $1.date }
            .compactMap { session in
                guard session.completedAt != nil,
                      let exercise = session.exercises.first(where: { $0.exerciseID == exerciseID }) else { return nil }
                let completedSets = exercise.sets.filter { $0.completed && $0.weight != nil && $0.repetitions != nil }
                guard !completedSets.isEmpty else { return nil }
                return WorkoutExerciseHistoryPoint(
                    sessionID: session.id,
                    date: session.date,
                    sets: completedSets
                )
            }
    }
}
