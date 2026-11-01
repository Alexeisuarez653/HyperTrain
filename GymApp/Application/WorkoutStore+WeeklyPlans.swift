import Foundation

extension WorkoutStore {
    func weeklyExercises(
        for group: TrainingMuscleGroup,
        weekContaining date: Date,
        calendar: Calendar = .current
    ) -> [ExerciseDefinition] {
        guard let exerciseIDs = resolvedWeeklyExerciseIDs(for: group, weekContaining: date, calendar: calendar) else {
            return []
        }

        let exercisesByID = Dictionary(uniqueKeysWithValues: data.exercises.map { ($0.id, $0) })
        return exerciseIDs.compactMap { exercisesByID[$0] }
    }

    func hasWeeklyRoutine(
        for group: TrainingMuscleGroup,
        weekContaining date: Date,
        calendar: Calendar = .current
    ) -> Bool {
        let weekStart = weekStart(for: date, calendar: calendar)
        return data.weeklyMuscleGroupRoutines.contains {
            $0.group == group && $0.weekStart == weekStart
        }
    }

    func addExerciseToWeeklyRoutine(
        group: TrainingMuscleGroup,
        weekContaining date: Date,
        exerciseID: UUID,
        calendar: Calendar = .current
    ) throws {
        guard let exercise = data.exercises.first(where: { $0.id == exerciseID }), group.matches(exercise) else {
            throw WorkoutStoreError.invalidRoutine
        }

        let weekStart = weekStart(for: date, calendar: calendar)
        let existingIDs = resolvedWeeklyExerciseIDs(for: group, weekContaining: date, calendar: calendar) ?? []
        let exerciseIDs = existingIDs + [exerciseID]
        upsertWeeklyRoutine(weekStart: weekStart, group: group, exerciseIDs: exerciseIDs)
        try persist()
    }

    func removeExerciseFromWeeklyRoutine(
        group: TrainingMuscleGroup,
        weekContaining date: Date,
        exerciseID: UUID,
        calendar: Calendar = .current
    ) throws {
        let weekStart = weekStart(for: date, calendar: calendar)
        let resolvedIDs = resolvedWeeklyExerciseIDs(for: group, weekContaining: date, calendar: calendar)
        let baseIDs = resolvedIDs ?? []
        upsertWeeklyRoutine(
            weekStart: weekStart,
            group: group,
            exerciseIDs: baseIDs.filter { $0 != exerciseID }
        )

        for index in data.weeklyMuscleGroupRoutines.indices where
            data.weeklyMuscleGroupRoutines[index].group == group &&
            data.weeklyMuscleGroupRoutines[index].weekStart >= weekStart {
            data.weeklyMuscleGroupRoutines[index].exerciseIDs.removeAll { $0 == exerciseID }
        }
        try persist()
    }

    private func resolvedWeeklyExerciseIDs(
        for group: TrainingMuscleGroup,
        weekContaining date: Date,
        calendar: Calendar
    ) -> [UUID]? {
        let weekStart = weekStart(for: date, calendar: calendar)
        if let exact = data.weeklyMuscleGroupRoutines.first(where: {
            $0.group == group && $0.weekStart == weekStart
        }) {
            return exact.exerciseIDs
        }

        return data.weeklyMuscleGroupRoutines
            .filter { $0.group == group && $0.weekStart < weekStart }
            .max { $0.weekStart < $1.weekStart }?
            .exerciseIDs
    }

    private func weekStart(for date: Date, calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    private func upsertWeeklyRoutine(
        weekStart: Date,
        group: TrainingMuscleGroup,
        exerciseIDs: [UUID]
    ) {
        if let index = data.weeklyMuscleGroupRoutines.firstIndex(where: {
            $0.group == group && $0.weekStart == weekStart
        }) {
            data.weeklyMuscleGroupRoutines[index].exerciseIDs = WeeklyMuscleGroupRoutine(
                weekStart: weekStart,
                group: group,
                exerciseIDs: exerciseIDs
            ).exerciseIDs
        } else {
            data.weeklyMuscleGroupRoutines.append(
                WeeklyMuscleGroupRoutine(weekStart: weekStart, group: group, exerciseIDs: exerciseIDs)
            )
        }
    }
}
