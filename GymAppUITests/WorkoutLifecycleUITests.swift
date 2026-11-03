import XCTest

final class WorkoutLifecycleUITests: GymAppUITestCase {
    func testStartingWorkoutsForTwoGroupsKeepsBothInProgress() throws {
        let bicepsStart = openWorkoutStartScreen()
        XCTAssertTrue(bicepsStart.beginButton.waitForExistence(timeout: 5))
        bicepsStart.beginButton.tap()
        XCTAssertTrue(app.buttons["workout.finishWorkout"].waitForExistence(timeout: 5))
        leaveWorkout()

        openWorkoutStartScreen(group: "chest")
        let beginChest = app.buttons["motivation.beginWorkout"]
        XCTAssertTrue(beginChest.waitForExistence(timeout: 5))
        beginChest.tap()
        XCTAssertTrue(app.buttons["workout.finishWorkout"].waitForExistence(timeout: 5))
        leaveWorkout()

        let continueButtons = app.buttons.matching(identifier: "continueWorkout")
        XCTAssertTrue(continueButtons.element(boundBy: 0).waitForExistence(timeout: 10))
        XCTAssertEqual(
            continueButtons.count,
            2,
            "Both in-progress workouts should be offered on Train. Hierarchy:\n\(app.debugDescription)"
        )

        continueButtons.element(boundBy: 0).tap()
        XCTAssertTrue(
            app.buttons["workout.finishWorkout"].waitForExistence(timeout: 5),
            "Continuing an in-progress workout should open its workout screen."
        )
        leaveWorkout()

        app.buttons["muscleGroup.biceps"].tap()
        XCTAssertTrue(
            app.buttons["weekly.continueWorkout"].waitForExistence(timeout: 5),
            "A group with an in-progress workout should offer continuing it."
        )
    }

    func testDiscardingActiveWorkoutRequiresConfirmation() throws {
        let startScreen = openWorkoutStartScreen()
        startScreen.beginButton.tap()

        let discardWorkout = app.buttons["workout.discardWorkout"]
        XCTAssertTrue(discardWorkout.waitForExistence(timeout: 5))
        discardWorkout.tap()
        cancelDestructiveConfirmation()
        XCTAssertTrue(app.buttons["workout.finishWorkout"].exists, "Canceling discard must keep the active workout open.")

        discardWorkout.tap()
        let confirmDiscard = app.buttons["workout.confirmDiscard"].firstMatch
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
        cancelDestructiveConfirmation()
        XCTAssertTrue(deleteWorkout.exists, "Canceling deletion must keep the completed workout visible.")

        deleteWorkout.tap()
        let confirmDelete = app.buttons["workout.confirmDelete"].firstMatch
        XCTAssertTrue(confirmDelete.waitForExistence(timeout: 5))
        confirmDelete.tap()
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 5), "Confirming deletion should return to the workout list.")
    }
}
