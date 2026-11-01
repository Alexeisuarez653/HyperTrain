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

    func testPreviousSetsFallsBackToUndatedExerciseBaseline() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Baseline", exerciseIDs: [exercise.id], targetSets: 1)
        let current = try store.startWorkout(routineID: routine.id)
        let baselineSets = [LoggedSet(setNumber: 1, weight: 70, repetitions: 8)]

        try store.saveExerciseBaseline(exerciseID: exercise.id, sets: baselineSets)

        XCTAssertEqual(store.previousSets(for: exercise.id, before: current), baselineSets)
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
        XCTAssertEqual(session.exercises[0].sets.count, 3)
        XCTAssertTrue(session.exercises[0].sets.allSatisfy { !$0.completed && $0.weight == nil && $0.repetitions == nil })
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
