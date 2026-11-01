import XCTest

final class WorkoutLifecycleUITests: GymAppUITestCase {
    func testDiscardingActiveWorkoutRequiresConfirmation() throws {
        let startScreen = openWorkoutStartScreen()
        startScreen.beginButton.tap()

        let discardWorkout = app.buttons["workout.discardWorkout"]
        XCTAssertTrue(discardWorkout.waitForExistence(timeout: 5))
        discardWorkout.tap()
        let cancelDiscard = app.buttons["workout.cancelDestructiveAction"]
        XCTAssertTrue(cancelDiscard.waitForExistence(timeout: 5))
        cancelDiscard.tap()
        XCTAssertTrue(app.buttons["workout.finishWorkout"].exists, "Canceling discard must keep the active workout open.")

        discardWorkout.tap()
        let confirmDiscard = app.buttons["workout.confirmDiscard"]
        XCTAssertTrue(confirmDiscard.waitForExistence(timeout: 5))
        confirmDiscard.tap()
        XCTAssertTrue(startScreen.bicepsGroup.waitForExistence(timeout: 5), "Confirming discard should return to the workout list.")
    }

    func testDeleteCompletedWorkoutRequiresConfirmation() throws {
        let bicepsGroup = completeWorkout()
        let trainTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Train' OR label == 'Entrenar'")
        ).firstMatch
        XCTAssertTrue(trainTab.waitForExistence(timeout: 5))
        trainTab.tap()
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 5))
        bicepsGroup.tap()

        let editWorkout = app.buttons["weekly.editWorkout"]
        XCTAssertTrue(editWorkout.waitForExistence(timeout: 5))
        editWorkout.tap()

        let deleteWorkout = app.buttons["workout.deleteWorkout"]
        XCTAssertTrue(deleteWorkout.waitForExistence(timeout: 5))
        deleteWorkout.tap()
        let cancelDelete = app.buttons["workout.cancelDestructiveAction"]
        XCTAssertTrue(cancelDelete.waitForExistence(timeout: 5))
        cancelDelete.tap()
        XCTAssertTrue(deleteWorkout.exists, "Canceling deletion must keep the completed workout visible.")

        deleteWorkout.tap()
        let confirmDelete = app.buttons["workout.confirmDelete"]
        XCTAssertTrue(confirmDelete.waitForExistence(timeout: 5))
        confirmDelete.tap()
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 5), "Confirming deletion should return to the workout list.")
    }
}
