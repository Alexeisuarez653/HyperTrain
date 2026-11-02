import Foundation

extension WorkoutStore {
    func deleteWorkout(sessionID: UUID) throws {
        guard let index = data.workoutSessions.firstIndex(where: { $0.id == sessionID }) else {
            throw WorkoutStoreError.sessionNotFound
        }
        guard data.workoutSessions[index].completedAt != nil else {
            throw WorkoutStoreError.workoutNotCompleted
        }

        try removeWorkout(at: index)
    }

    func discardWorkout(sessionID: UUID) throws {
        guard let index = data.workoutSessions.firstIndex(where: { $0.id == sessionID }) else {
            throw WorkoutStoreError.sessionNotFound
        }
        guard data.workoutSessions[index].completedAt == nil else {
            throw WorkoutStoreError.workoutNotInProgress
        }

        try removeWorkout(at: index)
    }

    private func removeWorkout(at index: Int) throws {
        let previousData = data
        let previousActiveSessionID = activeSessionID
        let removedSessionID = data.workoutSessions[index].id
        data.workoutSessions.remove(at: index)
        if activeSessionID == removedSessionID {
            activeSessionID = nil
            data.activeSessionID = nil
        }
        do {
            try persist()
        } catch {
            data = previousData
            activeSessionID = previousActiveSessionID
            throw error
        }
    }
}
