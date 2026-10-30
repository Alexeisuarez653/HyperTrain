import Foundation
import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

@MainActor
final class WorkoutStoreTests: XCTestCase {
    func testStoreSeedsDefaultExercisesAndAllowsCustomExercises() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let defaultCount = store.data.exercises.count

        let custom = try store.createExercise(name: "Cable fly", muscleGroup: "Chest", equipment: "Cable")

        XCTAssertGreaterThan(defaultCount, 0)
        XCTAssertTrue(custom.isDefault == false)
        XCTAssertTrue(store.data.exercises.contains(custom))
        XCTAssertEqual(try repository.load().exercises, store.data.exercises)
    }

    func testStartingRoutineUsesManualDateAndCreatesEmptyTargetSets() throws {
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

    func testPreviousSessionShowsTheLastEquivalentRoutineSession() throws {
        let repository = try SwiftDataGymRepository(inMemory: true)
        let store = try WorkoutStore(repository: repository)
        let exercise = store.data.exercises[0]
        let routine = try store.createRoutine(name: "Push", exerciseIDs: [exercise.id], targetSets: 1)
        let previousDate = Date(timeIntervalSince1970: 1_700_000_000)
        let currentDate = Date(timeIntervalSince1970: 1_700_604_800)
        let previous = try store.startWorkout(routineID: routine.id, date: previousDate)

        try store.updateSet(
            sessionID: previous.id,
            exerciseID: exercise.id,
            setNumber: 1,
            weight: 80,
            repetitions: 8,
            completed: true
        )
        _ = try store.startWorkout(routineID: routine.id, date: currentDate)

        let history = store.previousSession(for: exercise.id, routineID: routine.id, before: currentDate)

        XCTAssertEqual(history?.id, previous.id)
        XCTAssertEqual(history?.exercises[0].sets[0].weight, 80)
        XCTAssertEqual(history?.exercises[0].sets[0].repetitions, 8)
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
