import XCTest

final class WorkoutLifecycleUITests: GymAppUITestCase {
    func testWorkoutShowsLastSessionAndHistoricalMaximum() throws {
        _ = completeWorkout(weight: "50", repetitions: "8")
        _ = completeWorkout(weight: "30", repetitions: "10")

        let startScreen = openWorkoutStartScreen()
        XCTAssertTrue(startScreen.beginButton.waitForExistence(timeout: 5))
        startScreen.beginButton.tap()

        XCTAssertTrue(app.staticTexts["30 × 10"].waitForExistence(timeout: 5),
                      "Previous values should come from the most recent completed session.")
        let maxLoad = app.descendants(matching: .any)["workout.maxLoad"]
        XCTAssertTrue(maxLoad.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["50 kg"].exists,
                      "Maximum load should come from the earlier, heavier completed session.")
    }

    func testEnteringWeightAndRepetitionsCompletesSetWhenLeavingTheRow() throws {
        let startScreen = openWorkoutStartScreen()
        startScreen.beginButton.tap()

        let weightField = app.textFields["kg"].firstMatch
        XCTAssertTrue(weightField.waitForExistence(timeout: 5))
        weightField.tap()
        weightField.typeText("20")

        let repetitionsField = app.textFields["reps"].firstMatch
        XCTAssertTrue(repetitionsField.waitForExistence(timeout: 5))
        repetitionsField.tap()
        repetitionsField.typeText("10")

        let completeSet = app.buttons["set.complete.1"]
        XCTAssertTrue(completeSet.waitForExistence(timeout: 5))

        let completedLabel = NSPredicate(format: "label IN {'Completed set', 'Serie completada'}")
        let incompleteLabel = NSPredicate(format: "label IN {'Complete set', 'Completar serie'}")

        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: incompleteLabel, object: completeSet)], timeout: 3),
            .completed,
            "Typing weight and repetitions alone must not complete the set. Label: \(completeSet.label)"
        )

        let workoutScrollView = app.scrollViews.firstMatch
        XCTAssertTrue(workoutScrollView.exists)
        workoutScrollView.swipeDown()
        XCTAssertFalse(app.keyboards.firstMatch.waitForExistence(timeout: 2), "A downward swipe should dismiss the numeric keyboard.")

        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: completedLabel, object: completeSet)], timeout: 5),
            .completed,
            "Leaving the row with weight and repetitions should complete the set. Label: \(completeSet.label)"
        )

        weightField.tap()
        weightField.typeText("5")

        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: incompleteLabel, object: completeSet)], timeout: 5),
            .completed,
            "Editing a completed set should revert it to incomplete. Label: \(completeSet.label)"
        )
    }

    func testMovingToAnotherSetCompletesThePreviousOne() throws {
        let startScreen = openWorkoutStartScreen()
        startScreen.beginButton.tap()

        let weightField = app.textFields["kg"].firstMatch
        XCTAssertTrue(weightField.waitForExistence(timeout: 5))
        weightField.tap()
        weightField.typeText("20")

        let repetitionsField = app.textFields["reps"].firstMatch
        XCTAssertTrue(repetitionsField.waitForExistence(timeout: 5))
        repetitionsField.tap()
        repetitionsField.typeText("10")

        let addSet = app.buttons["workout.addSet"]
        XCTAssertTrue(addSet.waitForExistence(timeout: 5))
        addSet.tap()

        let secondWeightField = app.textFields.matching(identifier: "kg").element(boundBy: 1)
        XCTAssertTrue(secondWeightField.waitForExistence(timeout: 5))
        secondWeightField.tap()

        let completeSet = app.buttons["set.complete.1"]
        let completedLabel = NSPredicate(format: "label IN {'Completed set', 'Serie completada'}")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: completedLabel, object: completeSet)], timeout: 5),
            .completed,
            "Moving on to another set should complete the previous one. Label: \(completeSet.label)"
        )
    }

    func testRemovingAnAddedSetDeletesOnlyThatSet() throws {
        let startScreen = openWorkoutStartScreen()
        startScreen.beginButton.tap()

        let firstWeightField = app.textFields["kg"].firstMatch
        XCTAssertTrue(firstWeightField.waitForExistence(timeout: 5))

        let addSet = app.buttons["workout.addSet"]
        XCTAssertTrue(addSet.waitForExistence(timeout: 5))
        addSet.tap()

        let removeSet = app.buttons["workout.removeSet"]
        XCTAssertTrue(removeSet.waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.textFields.matching(identifier: "kg").count,
            2,
            "Adding a set should append a second empty row. Hierarchy:\n\(app.debugDescription)"
        )
        let addedRows = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        addedRows.name = "workout-set-added-transition"
        addedRows.lifetime = .keepAlways
        add(addedRows)

        removeSet.tap()

        XCTAssertEqual(
            app.textFields.matching(identifier: "kg").count,
            1,
            "Removing the untouched added set should leave only the original row."
        )
        let remainingRow = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        remainingRow.name = "workout-set-removed-transition"
        remainingRow.lifetime = .keepAlways
        add(remainingRow)
        XCTAssertFalse(removeSet.waitForExistence(timeout: 1), "An exercise must keep at least one set.")

        addSet.tap()
        let secondWeightField = app.textFields.matching(identifier: "kg").element(boundBy: 1)
        XCTAssertTrue(secondWeightField.waitForExistence(timeout: 5))
        secondWeightField.tap()
        secondWeightField.typeText("20")

        let dismissKeyboard = app.buttons["workout.dismissKeyboard"]
        XCTAssertTrue(dismissKeyboard.waitForExistence(timeout: 5))
        dismissKeyboard.tap()

        XCTAssertTrue(removeSet.waitForExistence(timeout: 5))
        removeSet.tap()
        let confirmRemove = app.buttons["workout.confirmRemoveSet"].firstMatch
        XCTAssertTrue(
            confirmRemove.waitForExistence(timeout: 5),
            "Removing a set with recorded values should ask for confirmation. Hierarchy:\n\(app.debugDescription)"
        )
        confirmRemove.tap()

        XCTAssertEqual(
            app.textFields.matching(identifier: "kg").count,
            1,
            "Confirming removal should delete the recorded set and leave the original row."
        )
    }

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
        let trainCards = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        trainCards.name = "train-in-progress-cards"
        trainCards.lifetime = .keepAlways
        add(trainCards)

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
