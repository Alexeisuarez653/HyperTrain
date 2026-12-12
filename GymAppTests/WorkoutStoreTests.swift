import Foundation
import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

@MainActor
final class WorkoutStoreTests: XCTestCase {
    func testAppEntryHapticGateOnlyAllowsOnePulse() {
        var gate = AppEntryHapticGate()

        XCTAssertTrue(gate.shouldPlay())
        XCTAssertFalse(gate.shouldPlay())
    }

    func testExistingDataWithoutWeeklyRoutinesRemainsReadable() throws {
        let legacyData = Data("""
        {
          "schemaVersion": 1,
          "exercises": [],
          "routines": [],
          "workoutSessions": [],
          "bodyWeightRecords": [],
          "exerciseBaselines": []
        }
        """.utf8)
        let decoder = JSONDecoder()

        let decoded = try decoder.decode(GymData.self, from: legacyData)

        XCTAssertTrue(decoded.weeklyMuscleGroupRoutines.isEmpty)
    }

    func testGymDataMigrationDistinguishesMissingPointerFromExplicitNone() throws {
        let olderUnfinished = WorkoutSession(id: UUID())
        let completed = WorkoutSession(id: UUID(), completedAt: Date(timeIntervalSince1970: 1_700_000_000))
        let latestUnfinished = WorkoutSession(id: UUID())
        let data = GymData(workoutSessions: [olderUnfinished, completed, latestUnfinished])

        let currentPayload = try JSONEncoder.gymApp.encode(data)
        var currentObject = try XCTUnwrap(JSONSerialization.jsonObject(with: currentPayload) as? [String: Any])
        XCTAssertTrue(currentObject["activeSessionID"] is NSNull)
        let explicitNone = try JSONDecoder.gymApp.decode(GymData.self, from: currentPayload)
        XCTAssertNil(explicitNone.activeSessionID)

        currentObject.removeValue(forKey: "activeSessionID")
        let legacyPayload = try JSONSerialization.data(withJSONObject: currentObject)
        let migrated = try JSONDecoder.gymApp.decode(GymData.self, from: legacyPayload)

        XCTAssertEqual(migrated.activeSessionID, latestUnfinished.id)
        XCTAssertEqual(migrated.workoutSessions.map(\.id), data.workoutSessions.map(\.id))

        let stalePointerPayload = try JSONEncoder.gymApp.encode(
            GymData(workoutSessions: [completed], activeSessionID: completed.id)
        )
        let stalePointer = try JSONDecoder.gymApp.decode(GymData.self, from: stalePointerPayload)
        XCTAssertNil(stalePointer.activeSessionID)
    }

    func testStoreSeedsDefaultExercisesAndAllowsCustomExercises() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let defaultCount = store.data.exercises.count

        let custom = try store.createExercise(name: "Cable fly", muscleGroup: "Chest", equipment: "Cable")

        XCTAssertGreaterThan(defaultCount, 0)
        XCTAssertTrue(custom.isDefault == false)
        XCTAssertTrue(store.data.exercises.contains(custom))
        XCTAssertTrue(store.data.exercises.contains { $0.name == "Jalón al pecho" && $0.muscleGroup == "Back" })
        XCTAssertTrue(store.data.exercises.contains { $0.name == "Overhead press" && $0.muscleGroup == "Chest" })
        XCTAssertTrue(store.data.exerciseBaselines.contains {
            $0.exerciseID == store.data.exercises.first(where: { $0.name == "Jalón al pecho" })?.id
        })
        XCTAssertEqual(try repository.load().exercises, store.data.exercises)
    }

    func testDefaultCatalogIncludesExercisesForEveryMuscleGroup() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)

        for group in TrainingMuscleGroup.allCases {
            XCTAssertFalse(
                store.data.exercises.filter(group.matches).isEmpty,
                "Expected seeded exercises for \(group.rawValue)"
            )
        }
        XCTAssertTrue(store.data.exercises.contains { $0.name == "Barbell curl" && $0.muscleGroup == "Biceps" })
    }

    func testCreatingRoutineWithoutExercisesIsRejected() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)

        XCTAssertThrowsError(try store.createRoutine(name: "Empty routine", exerciseIDs: [])) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .invalidRoutine)
        }
        XCTAssertTrue(store.data.routines.isEmpty)
    }

    func testPreviousSetsDoesNotTreatUndatedExerciseBaselineAsSessionHistory() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Baseline", exerciseIDs: [exercise.id], targetSets: 1)
        let current = try store.startWorkout(routineID: routine.id)
        let baselineSets = [LoggedSet(setNumber: 1, weight: 70, repetitions: 8)]

        try store.saveExerciseBaseline(exerciseID: exercise.id, sets: baselineSets)

        XCTAssertNil(store.previousSets(for: exercise.id, before: current))
        XCTAssertNil(store.maximumRecordedLoad(for: exercise.id))
    }

    func testMaximumRecordedLoadUsesCompletedHistoryAndConvertsUnits() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = try store.createExercise(name: "Max-load squat", muscleGroup: "Legs")
        let firstDate = Date(timeIntervalSince1970: 1_700_000_000)
        let secondDate = Date(timeIntervalSince1970: 1_700_086_400)
        let currentDate = Date(timeIntervalSince1970: 1_700_172_800)

        let first = try store.startWorkout(exerciseIDs: [exercise.id], date: firstDate)
        try store.updateSet(sessionID: first.id, exerciseID: exercise.id, setNumber: 1, weight: 100, repetitions: 8, completed: true)
        try store.finishWorkout(sessionID: first.id)
        let second = try store.startWorkout(exerciseIDs: [exercise.id], date: secondDate)
        try store.updateSet(sessionID: second.id, exerciseID: exercise.id, setNumber: 1, weight: 90, repetitions: 8, completed: true)
        try store.finishWorkout(sessionID: second.id)
        try store.saveExerciseBaseline(
            exerciseID: exercise.id,
            sets: [LoggedSet(setNumber: 1, weight: 250, repetitions: 8)]
        )
        let inProgress = try store.startWorkout(exerciseIDs: [exercise.id], date: currentDate)
        try store.updateSet(sessionID: inProgress.id, exerciseID: exercise.id, setNumber: 1, weight: 300, repetitions: 8, completed: false)

        XCTAssertEqual(store.previousSets(for: exercise.id, before: inProgress)?.first?.weight, 90)
        XCTAssertEqual(store.maximumRecordedLoad(for: exercise.id), 100)
        XCTAssertEqual(store.maximumRecordedLoad(for: exercise.id, in: .pounds) ?? 0, 220.46226218, accuracy: 0.000001)
    }

    func testWeeklyExercisesStartEmptyAndRemainWeekSpecificAfterSelection() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let calendar = Calendar(identifier: .gregorian)
        let weekStart = Date(timeIntervalSince1970: 1_700_000_000)
        let first = try store.createExercise(name: "Weekly squat", muscleGroup: "Legs")
        let second = try store.createExercise(name: "Weekly lunge", muscleGroup: "Legs")

        XCTAssertTrue(store.weeklyExercises(for: .legs, weekContaining: weekStart, calendar: calendar).isEmpty)

        try store.addExerciseToWeeklyRoutine(
            group: .legs,
            weekContaining: weekStart,
            exerciseID: first.id,
            calendar: calendar
        )
        try store.addExerciseToWeeklyRoutine(
            group: .legs,
            weekContaining: weekStart,
            exerciseID: second.id,
            calendar: calendar
        )

        XCTAssertEqual(
            store.weeklyExercises(for: .legs, weekContaining: weekStart, calendar: calendar).map(\.id),
            [first.id, second.id]
        )
        let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart)!
        XCTAssertEqual(
            store.weeklyExercises(for: .legs, weekContaining: nextWeek, calendar: calendar).map(\.id),
            [first.id, second.id]
        )
    }

    func testRemovingTheLastWeeklyExerciseKeepsThePlanExplicitlyEmpty() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let calendar = Calendar(identifier: .gregorian)
        let weekStart = Date(timeIntervalSince1970: 1_700_000_000)
        let exercise = try store.createExercise(name: "Only weekly squat", muscleGroup: "Legs")

        try store.addExerciseToWeeklyRoutine(group: .legs, weekContaining: weekStart, exerciseID: exercise.id, calendar: calendar)
        try store.removeExerciseFromWeeklyRoutine(group: .legs, weekContaining: weekStart, exerciseID: exercise.id, calendar: calendar)

        XCTAssertTrue(store.hasWeeklyRoutine(for: .legs, weekContaining: weekStart, calendar: calendar))
        XCTAssertTrue(store.weeklyExercises(for: .legs, weekContaining: weekStart, calendar: calendar).isEmpty)
    }

    func testRemovingWeeklyExerciseAlsoRemovesItFromFutureInheritedWeeks() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let calendar = Calendar(identifier: .gregorian)
        let weekStart = Date(timeIntervalSince1970: 1_700_000_000)
        let first = try store.createExercise(name: "Persistent squat", muscleGroup: "Legs")
        let second = try store.createExercise(name: "Persistent lunge", muscleGroup: "Legs")

        try store.addExerciseToWeeklyRoutine(group: .legs, weekContaining: weekStart, exerciseID: first.id, calendar: calendar)
        try store.addExerciseToWeeklyRoutine(group: .legs, weekContaining: weekStart, exerciseID: second.id, calendar: calendar)
        try store.removeExerciseFromWeeklyRoutine(group: .legs, weekContaining: weekStart, exerciseID: first.id, calendar: calendar)

        let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart)!
        XCTAssertEqual(
            store.weeklyExercises(for: .legs, weekContaining: weekStart, calendar: calendar).map(\.id),
            [second.id]
        )
        XCTAssertEqual(
            store.weeklyExercises(for: .legs, weekContaining: nextWeek, calendar: calendar).map(\.id),
            [second.id]
        )
    }

    func testStartingRoutineUsesManualDateAndBeginsWithOneEmptySet() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Leg day", exerciseIDs: [exercise.id], targetSets: 3, targetRepetitions: 8)
        let workoutDate = Date(timeIntervalSince1970: 1_700_000_000)

        let session = try store.startWorkout(routineID: routine.id, date: workoutDate)

        XCTAssertEqual(session.date, workoutDate)
        XCTAssertEqual(session.exercises[0].sets.count, 1)
        XCTAssertTrue(session.exercises[0].sets.allSatisfy { !$0.completed && $0.weight == nil && $0.repetitions == nil })
    }

    func testActiveWorkoutAndEnteredValuesSurviveStoreRecreation() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let firstStore = try WorkoutStore(repository: repository)
        let exercise = firstStore.data.exercises[0]
        let session = try firstStore.startWorkout(exerciseIDs: [exercise.id])
        try firstStore.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 47.5,
            repetitions: 11,
            completed: false
        )

        let recreatedStore = try WorkoutStore(repository: repository)
        let restoredSession = try XCTUnwrap(
            recreatedStore.data.workoutSessions.first(where: { $0.id == session.id })
        )

        XCTAssertEqual(recreatedStore.activeSessionID, session.id)
        XCTAssertEqual(recreatedStore.data.workoutSessions.count, 1)
        XCTAssertNil(restoredSession.completedAt)
        XCTAssertEqual(restoredSession.exercises[0].sets[0].weight, 47.5)
        XCTAssertEqual(restoredSession.exercises[0].sets[0].repetitions, 11)
        XCTAssertFalse(restoredSession.exercises[0].sets[0].completed)
    }

    func testAddingSetCreatesTheNextEmptySet() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let session = try store.startWorkout(exerciseIDs: [exercise.id])

        let addedSet = try store.addSet(sessionID: session.id, exerciseID: exercise.id)

        XCTAssertEqual(addedSet.setNumber, 2)
        let updatedSession = store.data.workoutSessions.first(where: { $0.id == session.id })
        XCTAssertEqual(updatedSession?.exercises[0].sets.count, 2)
        XCTAssertTrue(updatedSession?.exercises[0].sets[1].completed == false)
    }

    func testRemovingSetDeletesItRenumbersRemainingSetsAndPersists() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let session = try store.startWorkout(exerciseIDs: [exercise.id])
        _ = try store.addSet(sessionID: session.id, exerciseID: exercise.id)
        _ = try store.addSet(sessionID: session.id, exerciseID: exercise.id)
        try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 40,
            repetitions: 10,
            completed: true
        )
        try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 2,
            weight: 45,
            repetitions: 8,
            completed: true
        )
        try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 3,
            weight: 50,
            repetitions: 6,
            completed: false
        )

        try store.removeSet(sessionID: session.id, exerciseID: exercise.id, setNumber: 2)

        let sets = try XCTUnwrap(
            store.data.workoutSessions.first(where: { $0.id == session.id })?.exercises.first?.sets
        )
        XCTAssertEqual(sets.map(\.setNumber), [1, 2])
        XCTAssertEqual(sets.map(\.weight), [40, 50])
        XCTAssertEqual(sets.map(\.repetitions), [10, 6])
        XCTAssertEqual(sets.map(\.completed), [true, false])
        XCTAssertEqual(try repository.load().workoutSessions.first?.exercises.first?.sets, sets)

        try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 2,
            weight: 55,
            repetitions: 5,
            completed: true
        )
        let renumberedSets = try XCTUnwrap(
            store.data.workoutSessions.first(where: { $0.id == session.id })?.exercises.first?.sets
        )
        XCTAssertEqual(renumberedSets.map(\.weight), [40, 55])
    }

    func testRemovingTheOnlySetIsRejected() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let session = try store.startWorkout(exerciseIDs: [exercise.id])

        XCTAssertThrowsError(
            try store.removeSet(sessionID: session.id, exerciseID: exercise.id, setNumber: 1)
        ) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .minimumSetRequired)
        }
        XCTAssertEqual(
            store.data.workoutSessions.first(where: { $0.id == session.id })?.exercises.first?.sets.count,
            1
        )
    }

    func testRemovingMissingSetThrows() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let session = try store.startWorkout(exerciseIDs: [exercise.id])
        _ = try store.addSet(sessionID: session.id, exerciseID: exercise.id)

        XCTAssertThrowsError(
            try store.removeSet(sessionID: session.id, exerciseID: exercise.id, setNumber: 99)
        ) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .sessionSetNotFound)
        }
        XCTAssertEqual(
            store.data.workoutSessions.first(where: { $0.id == session.id })?.exercises.first?.sets.count,
            2
        )
    }

    func testDeletingCompletedWorkoutRemovesOnlySelectedSessionAndPreservesSharedData() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = try store.createExercise(name: "Delete target", muscleGroup: "Legs")
        let routine = try store.createRoutine(name: "Retained routine", exerciseIDs: [exercise.id])
        let baseline = [LoggedSet(setNumber: 1, weight: 70, repetitions: 8)]
        try store.saveExerciseBaseline(exerciseID: exercise.id, sets: baseline)

        let target = try store.startWorkout(routineID: routine.id)
        try store.updateSet(
            sessionID: target.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 80,
            repetitions: 8,
            completed: true
        )
        try store.finishWorkout(sessionID: target.id)
        let retained = try store.startWorkout(routineID: routine.id)
        try store.updateSet(
            sessionID: retained.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: retained.id)

        try store.deleteWorkout(sessionID: target.id)

        XCTAssertEqual(store.data.workoutSessions.map(\.id), [retained.id])
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), [retained.id])
        XCTAssertTrue(store.data.exercises.contains { $0.id == exercise.id })
        XCTAssertTrue(store.data.routines.contains { $0.id == routine.id })
        XCTAssertEqual(store.data.exerciseBaselines.first { $0.exerciseID == exercise.id }?.sets, baseline)
        XCTAssertNil(store.activeSessionID)
    }

    func testDeletingCompletedWorkoutPreservesDifferentActiveSession() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let completed = try store.startWorkout(exerciseIDs: [exercise.id])
        try store.updateSet(
            sessionID: completed.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: completed.id)
        let active = try store.startWorkout(exerciseIDs: [exercise.id])

        try store.deleteWorkout(sessionID: completed.id)

        XCTAssertEqual(store.data.workoutSessions.map(\.id), [active.id])
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), [active.id])
        XCTAssertEqual(store.activeSessionID, active.id)
    }

    func testDiscardingInProgressWorkoutLeavesCompletedWorkoutAndClearsActiveSession() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let completed = try store.startWorkout(exerciseIDs: [exercise.id])
        try store.updateSet(
            sessionID: completed.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: completed.id)
        let active = try store.startWorkout(exerciseIDs: [exercise.id])

        try store.discardWorkout(sessionID: active.id)

        XCTAssertEqual(store.data.workoutSessions.map(\.id), [completed.id])
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), [completed.id])
        XCTAssertNil(store.activeSessionID)
        XCTAssertNil(try repository.load().activeSessionID)
        let recreatedStore = try WorkoutStore(repository: repository)
        XCTAssertNil(recreatedStore.activeSessionID)
        XCTAssertEqual(recreatedStore.data.workoutSessions.map(\.id), [completed.id])
        XCTAssertTrue(store.data.exercises.contains { $0.id == exercise.id })
    }

    func testDeletingInProgressWorkoutIsRejectedWithoutChangingState() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let active = try store.startWorkout(exerciseIDs: [store.data.exercises[0].id])
        let dataBeforeDelete = store.data

        XCTAssertThrowsError(try store.deleteWorkout(sessionID: active.id)) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .workoutNotCompleted)
        }

        XCTAssertEqual(store.data.workoutSessions.map(\.id), dataBeforeDelete.workoutSessions.map(\.id))
        XCTAssertEqual(store.activeSessionID, active.id)
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), dataBeforeDelete.workoutSessions.map(\.id))
    }

    func testDiscardingCompletedWorkoutIsRejectedWithoutChangingState() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let completed = try store.startWorkout(exerciseIDs: [exercise.id])
        try store.updateSet(
            sessionID: completed.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: completed.id)
        let dataBeforeDiscard = store.data

        XCTAssertThrowsError(try store.discardWorkout(sessionID: completed.id)) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .workoutNotInProgress)
        }

        XCTAssertEqual(store.data.workoutSessions, dataBeforeDiscard.workoutSessions)
        XCTAssertNil(store.activeSessionID)
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), dataBeforeDiscard.workoutSessions.map(\.id))
    }

    func testDeletingUnknownWorkoutLeavesDataAndActiveSessionUnchanged() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let active = try store.startWorkout(exerciseIDs: [exercise.id])
        let dataBeforeDelete = store.data

        XCTAssertThrowsError(try store.deleteWorkout(sessionID: UUID())) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .sessionNotFound)
        }

        XCTAssertEqual(store.data.workoutSessions, dataBeforeDelete.workoutSessions)
        XCTAssertEqual(store.activeSessionID, active.id)
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), dataBeforeDelete.workoutSessions.map(\.id))
    }

    func testDiscardingUnknownWorkoutLeavesDataAndActiveSessionUnchanged() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let active = try store.startWorkout(exerciseIDs: [store.data.exercises[0].id])
        let dataBeforeDiscard = store.data

        XCTAssertThrowsError(try store.discardWorkout(sessionID: UUID())) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .sessionNotFound)
        }

        XCTAssertEqual(store.data, dataBeforeDiscard)
        XCTAssertEqual(store.activeSessionID, active.id)
        XCTAssertEqual(try repository.load().workoutSessions.map(\.id), dataBeforeDiscard.workoutSessions.map(\.id))
    }

    func testDeleteSaveFailureLeavesInMemoryAndPersistedStateUnchanged() throws {
        let repository = ControllableGymRepository()
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let completed = try store.startWorkout(exerciseIDs: [exercise.id])
        try store.updateSet(
            sessionID: completed.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: completed.id)
        let dataBeforeDelete = store.data
        repository.failNextSave = true

        XCTAssertThrowsError(try store.deleteWorkout(sessionID: completed.id)) { error in
            XCTAssertEqual(error as? GymRepositoryError, .storageUnavailable)
        }

        XCTAssertEqual(store.data, dataBeforeDelete)
        XCTAssertEqual(repository.storedData, dataBeforeDelete)
        XCTAssertNil(store.activeSessionID)
    }

    func testDiscardSaveFailureLeavesInMemoryAndPersistedStateUnchanged() throws {
        let repository = ControllableGymRepository()
        let store = try WorkoutStore(repository: repository)
        let active = try store.startWorkout(exerciseIDs: [store.data.exercises[0].id])
        let dataBeforeDiscard = store.data
        repository.failNextSave = true

        XCTAssertThrowsError(try store.discardWorkout(sessionID: active.id)) { error in
            XCTAssertEqual(error as? GymRepositoryError, .storageUnavailable)
        }

        XCTAssertEqual(store.data, dataBeforeDiscard)
        XCTAssertEqual(repository.storedData, dataBeforeDiscard)
        XCTAssertEqual(store.activeSessionID, active.id)
    }

    func testFinishingOneInProgressWorkoutPromotesTheOlderInProgressSession() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let olderUnfinished = try store.startWorkout(exerciseIDs: [exercise.id])
        let active = try store.startWorkout(exerciseIDs: [exercise.id])
        try store.updateSet(
            sessionID: active.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 72.5,
            repetitions: 8,
            completed: false
        )

        try store.finishWorkout(sessionID: active.id)

        let recreatedStore = try WorkoutStore(repository: repository)
        XCTAssertEqual(recreatedStore.activeSessionID, olderUnfinished.id)
        XCTAssertEqual(try repository.load().activeSessionID, olderUnfinished.id)
        XCTAssertEqual(recreatedStore.inProgressSessions.map(\.id), [olderUnfinished.id])
        XCTAssertEqual(recreatedStore.data.workoutSessions.map(\.id), [olderUnfinished.id, active.id])
        XCTAssertNil(recreatedStore.data.workoutSessions.first(where: { $0.id == olderUnfinished.id })?.completedAt)
        XCTAssertNotNil(recreatedStore.data.workoutSessions.first(where: { $0.id == active.id })?.completedAt)
    }

    func testStartingWorkoutForAnotherGroupKeepsBothSessionsInProgress() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let chestExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.chest.matches($0) })

        let bicepsSession = try store.startWorkout(exerciseIDs: [bicepsExercise.id])
        let chestSession = try store.startWorkout(exerciseIDs: [chestExercise.id])

        XCTAssertEqual(store.inProgressSessions.map(\.id), [chestSession.id, bicepsSession.id])
        XCTAssertEqual(store.activeSessionID, chestSession.id)
        XCTAssertNil(store.data.workoutSessions.first { $0.id == bicepsSession.id }?.completedAt)
        XCTAssertNil(store.data.workoutSessions.first { $0.id == chestSession.id }?.completedAt)
    }

    func testFinishingOneOfTwoInProgressWorkoutsKeepsTheOtherActive() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let chestExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.chest.matches($0) })
        let bicepsSession = try store.startWorkout(exerciseIDs: [bicepsExercise.id])
        let chestSession = try store.startWorkout(exerciseIDs: [chestExercise.id])
        try store.updateSet(
            sessionID: chestSession.id,
            exerciseID: chestExercise.id,
            setNumber: 1,
            weight: 40,
            repetitions: 10,
            completed: true
        )

        try store.finishWorkout(sessionID: chestSession.id)

        XCTAssertEqual(store.inProgressSessions.map(\.id), [bicepsSession.id])
        XCTAssertEqual(store.activeSessionID, bicepsSession.id)
        XCTAssertEqual(try repository.load().activeSessionID, bicepsSession.id)
        XCTAssertNotNil(store.data.workoutSessions.first { $0.id == chestSession.id }?.completedAt)
    }

    func testDiscardingOneOfTwoInProgressWorkoutsKeepsTheOtherActive() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let chestExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.chest.matches($0) })
        let bicepsSession = try store.startWorkout(exerciseIDs: [bicepsExercise.id])
        let chestSession = try store.startWorkout(exerciseIDs: [chestExercise.id])

        try store.discardWorkout(sessionID: chestSession.id)

        XCTAssertEqual(store.inProgressSessions.map(\.id), [bicepsSession.id])
        XCTAssertEqual(store.activeSessionID, bicepsSession.id)
        XCTAssertEqual(try repository.load().activeSessionID, bicepsSession.id)
        XCTAssertFalse(store.data.workoutSessions.contains { $0.id == chestSession.id })
    }

    func testRecreatedStoreRestoresEveryInProgressWorkout() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let chestExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.chest.matches($0) })
        let bicepsSession = try store.startWorkout(exerciseIDs: [bicepsExercise.id])
        let chestSession = try store.startWorkout(exerciseIDs: [chestExercise.id])

        let recreatedStore = try WorkoutStore(repository: repository)

        XCTAssertEqual(recreatedStore.inProgressSessions.map(\.id), [chestSession.id, bicepsSession.id])
        XCTAssertEqual(recreatedStore.activeSessionID, chestSession.id)
    }

    func testInProgressSessionForGroupFindsTheMatchingWorkout() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let chestExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.chest.matches($0) })
        let bicepsSession = try store.startWorkout(exerciseIDs: [bicepsExercise.id])
        let chestSession = try store.startWorkout(exerciseIDs: [chestExercise.id])
        let now = Date.now

        XCTAssertEqual(store.inProgressSession(for: .biceps, weekContaining: now)?.id, bicepsSession.id)
        XCTAssertEqual(store.inProgressSession(for: .chest, weekContaining: now)?.id, chestSession.id)
        XCTAssertNil(store.inProgressSession(for: .legs, weekContaining: now))
    }

    func testInProgressSessionIgnoresWorkoutsFromAnotherWeek() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let bicepsExercise = try XCTUnwrap(store.data.exercises.first { TrainingMuscleGroup.biceps.matches($0) })
        let lastWeek = try XCTUnwrap(Calendar.current.date(byAdding: .weekOfYear, value: -1, to: .now))

        let session = try store.startWorkout(exerciseIDs: [bicepsExercise.id], date: lastWeek)

        XCTAssertEqual(store.inProgressSession(for: .biceps, weekContaining: lastWeek)?.id, session.id)
        XCTAssertNil(store.inProgressSession(for: .biceps, weekContaining: .now))
    }

    func testWorkoutSessionSummaryCountsOnlyCompletedSetsAndConvertsMixedUnits() {
        let exerciseID = UUID()
        let secondExerciseID = UUID()
        let session = WorkoutSession(exercises: [
            WorkoutExerciseLog(exerciseID: exerciseID, sets: [
                LoggedSet(setNumber: 1, weight: 100, unit: .kilograms, repetitions: 5, completed: true),
                LoggedSet(setNumber: 2, weight: 100, unit: .pounds, repetitions: 10, completed: true),
                LoggedSet(setNumber: 3, weight: 90, unit: .kilograms, repetitions: 8, completed: false),
                LoggedSet(setNumber: 4, weight: nil, unit: .kilograms, repetitions: 8, completed: true),
                LoggedSet(setNumber: 5, weight: 70, unit: .kilograms, repetitions: nil, completed: true)
            ]),
            WorkoutExerciseLog(exerciseID: secondExerciseID, sets: [
                LoggedSet(setNumber: 1, weight: 0, unit: .kilograms, repetitions: 0, completed: true)
            ])
        ])

        let summary = ProgressCalculator.workoutSessionSummary(for: session)

        XCTAssertEqual(summary.completedExerciseCount, 2)
        XCTAssertEqual(summary.completedSetCount, 3)
        XCTAssertEqual(summary.totalVolumeInKilograms, 953.59237, accuracy: 0.000001)
    }

    func testWorkoutSessionSummaryHandlesEmptyAndIncompleteSessions() {
        let empty = ProgressCalculator.workoutSessionSummary(for: WorkoutSession())
        let incomplete = ProgressCalculator.workoutSessionSummary(for: WorkoutSession(exercises: [
            WorkoutExerciseLog(exerciseID: UUID(), sets: [
                LoggedSet(setNumber: 1, weight: nil, repetitions: 8, completed: true),
                LoggedSet(setNumber: 2, weight: 20, repetitions: nil, completed: true),
                LoggedSet(setNumber: 3, weight: 20, repetitions: 8, completed: false)
            ])
        ]))

        for summary in [empty, incomplete] {
            XCTAssertEqual(summary.completedExerciseCount, 0)
            XCTAssertEqual(summary.completedSetCount, 0)
            XCTAssertEqual(summary.totalVolumeInKilograms, 0)
        }
    }

    func testFinishingWorkoutPromotesEnteredSetsAndCountsTheMuscleGroup() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = try store.createExercise(name: "Finish squat", muscleGroup: "Legs")
        let workoutDate = Date(timeIntervalSince1970: 1_700_000_000)
        let session = try store.startWorkout(exerciseIDs: [exercise.id], date: workoutDate)

        try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 80,
            repetitions: 8,
            completed: false
        )
        try store.finishWorkout(sessionID: session.id)

        let finished = store.data.workoutSessions.first(where: { $0.id == session.id })
        XCTAssertNotNil(finished?.completedAt)
        XCTAssertTrue(finished?.exercises[0].sets[0].completed == true)
        XCTAssertEqual(finished?.exercises[0].sets[0].weight, 80)
        XCTAssertEqual(finished?.exercises[0].sets[0].repetitions, 8)
        let persisted = try repository.load().workoutSessions.first(where: { $0.id == session.id })
        XCTAssertEqual(persisted?.exercises, finished?.exercises)
        XCTAssertNotNil(persisted?.completedAt)
        XCTAssertEqual(
            TrainingMuscleGroup.legs.weeklyWorkoutCount(
                sessions: store.data.workoutSessions,
                exercises: store.data.exercises,
                weekContaining: workoutDate
            ),
            1
        )
    }

    func testFinishingEmptyWorkoutIsRejectedWithoutMarkingCompleted() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let session = try store.startWorkout(exerciseIDs: [exercise.id])

        XCTAssertThrowsError(try store.finishWorkout(sessionID: session.id)) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .noCompletedSets)
        }
        XCTAssertNil(store.data.workoutSessions.first(where: { $0.id == session.id })?.completedAt)
        XCTAssertEqual(store.activeSessionID, session.id)
    }

    func testStartingRoutineForMuscleGroupIncludesOnlyThatGroupsExercises() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let legs = try store.createExercise(name: "Test squat", muscleGroup: "Legs")
        let chest = try store.createExercise(name: "Test press", muscleGroup: "Chest")
        let routine = try store.createRoutine(name: "Mixed source routine", exerciseIDs: [legs.id, chest.id], targetSets: 2)

        let session = try store.startWorkout(routineID: routine.id, exerciseIDs: [chest.id])

        XCTAssertEqual(session.exercises.map(\.exerciseID), [chest.id])
        XCTAssertEqual(session.exercises[0].sets.count, 1)
    }

    func testPreviousSessionShowsTheLastCompletedExerciseAcrossRoutines() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let firstRoutine = try store.createRoutine(name: "Legs", exerciseIDs: [exercise.id], targetSets: 1)
        let secondRoutine = try store.createRoutine(name: "Full body", exerciseIDs: [exercise.id], targetSets: 1)
        let previousDate = Date(timeIntervalSince1970: 1_700_000_000)
        let currentDate = Date(timeIntervalSince1970: 1_700_604_800)
        let previous = try store.startWorkout(routineID: firstRoutine.id, date: previousDate)

        try store.updateSet(
            sessionID: previous.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 80,
            repetitions: 8,
            completed: true
        )
        try store.finishWorkout(sessionID: previous.id)
        let current = try store.startWorkout(routineID: secondRoutine.id, date: currentDate)

        let history = store.previousSession(for: exercise.id, before: current)

        XCTAssertEqual(history?.id, previous.id)
        XCTAssertEqual(history?.exercises[0].sets[0].weight, 80)
        XCTAssertEqual(history?.exercises[0].sets[0].repetitions, 8)
    }

    func testPreviousSessionIgnoresAnIncompleteNewerExerciseSession() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Routine", exerciseIDs: [exercise.id], targetSets: 1)
        let completedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let incompleteDate = Date(timeIntervalSince1970: 1_700_086_400)
        let currentDate = Date(timeIntervalSince1970: 1_700_172_800)
        let completed = try store.startWorkout(routineID: routine.id, date: completedDate)

        try store.updateSet(
            sessionID: completed.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 60,
            repetitions: 10,
            completed: true
        )
        try store.finishWorkout(sessionID: completed.id)
        _ = try store.startWorkout(routineID: routine.id, date: incompleteDate)
        let current = try store.startWorkout(routineID: routine.id, date: currentDate)

        let history = store.previousSession(for: exercise.id, before: current)

        XCTAssertEqual(history?.id, completed.id)
    }

    func testCompletedSetRequiresWeightAndRepetitions() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Test", exerciseIDs: [exercise.id], targetSets: 1)
        let session = try store.startWorkout(routineID: routine.id)

        XCTAssertThrowsError(try store.updateSet(
            sessionID: session.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: nil,
            repetitions: 8,
            completed: true
        )) { error in
            XCTAssertEqual(error as? WorkoutStoreError, .incompleteSet)
        }
    }
}

@MainActor
private final class ControllableGymRepository: GymRepository {
    private(set) var storedData = GymData()
    var failNextSave = false

    func load() throws -> GymData {
        storedData
    }

    func save(_ data: GymData) throws {
        guard !failNextSave else {
            failNextSave = false
            throw GymRepositoryError.storageUnavailable
        }
        storedData = data
    }
}
