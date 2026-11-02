import XCTest

final class WeeklyWorkoutEditingUITests: GymAppUITestCase {
    func testExercisePickerFiltersAsYouTypeAndAllowsMultipleSelections() throws {
        let chestGroup = app.buttons["muscleGroup.chest"]
        XCTAssertTrue(chestGroup.waitForExistence(timeout: 10))
        chestGroup.tap()

        let addExerciseFromEmptyState = app.buttons["weekly.emptyState.addExercise"]
        XCTAssertTrue(addExerciseFromEmptyState.waitForExistence(timeout: 5))
        addExerciseFromEmptyState.tap()
        let addExercise = app.buttons["weekly.addExercise"]
        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("ben")
        XCTAssertTrue(app.buttons["exercise.Bench press"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["exercise.Barbell curl"].exists)

        searchField.typeText("ch")
        XCTAssertTrue(app.buttons["exercise.Bench press"].waitForExistence(timeout: 5))
        let benchPress = app.buttons["exercise.Bench press"]
        benchPress.tap()

        XCTAssertTrue(searchField.exists)
        XCTAssertFalse(benchPress.exists)
        let dumbbellBenchPress = app.buttons["exercise.Dumbbell bench press"]
        XCTAssertTrue(dumbbellBenchPress.waitForExistence(timeout: 5))
        dumbbellBenchPress.tap()

        XCTAssertTrue(searchField.exists)
        XCTAssertFalse(dumbbellBenchPress.exists)
        closeExercisePicker()
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))

        let removeExercise = app.buttons["weekly.removeExercise"]
        XCTAssertTrue(removeExercise.isEnabled)
        removeExercise.tap()

        let selectedBenchPress = app.buttons["exercise.Bench press"]
        XCTAssertTrue(selectedBenchPress.waitForExistence(timeout: 5))
        selectedBenchPress.tap()
        XCTAssertTrue(searchField.exists)
        XCTAssertFalse(selectedBenchPress.exists)

        let selectedDumbbellBenchPress = app.buttons["exercise.Dumbbell bench press"]
        XCTAssertTrue(selectedDumbbellBenchPress.waitForExistence(timeout: 5))
        selectedDumbbellBenchPress.tap()
        XCTAssertTrue(searchField.exists)
        XCTAssertFalse(selectedDumbbellBenchPress.exists)
        closeExercisePicker()
        addExerciseFromEmptyState.tap()
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "bench".count))
        XCTAssertTrue(app.buttons["exercise.Bench press"].waitForExistence(timeout: 5))
        searchField.typeText("bench")
        XCTAssertTrue(app.buttons["exercise.Dumbbell bench press"].waitForExistence(timeout: 5))
        closeExercisePicker()
    }

    func testCustomExerciseCanBeCreatedFromWeeklyPicker() throws {
        let bicepsGroup = app.buttons["muscleGroup.biceps"]
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 10))
        bicepsGroup.tap()

        let emptyStateAdd = app.buttons["weekly.emptyState.addExercise"]
        XCTAssertTrue(emptyStateAdd.waitForExistence(timeout: 5))
        emptyStateAdd.tap()

        let addCustomExercise = app.buttons["weekly.exercisePicker.addCustom"]
        XCTAssertTrue(addCustomExercise.waitForExistence(timeout: 5))
        addCustomExercise.tap()

        let exerciseName = app.textFields["customExercise.name"]
        XCTAssertTrue(exerciseName.waitForExistence(timeout: 5))
        exerciseName.tap()
        exerciseName.typeText("Cable curl custom")

        let saveExercise = app.buttons["customExercise.add"]
        let saveButtonEnabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isEnabled == true"),
            object: saveExercise
        )
        XCTAssertEqual(XCTWaiter.wait(for: [saveButtonEnabled], timeout: 5), .completed)
        saveExercise.tap()

        closeExercisePicker()
        XCTAssertTrue(app.staticTexts["Cable curl custom"].waitForExistence(timeout: 5))
    }

    func testCompletedWorkoutCanBeEdited() throws {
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

        let savedWeight = app.textFields["kg"].firstMatch
        XCTAssertTrue(savedWeight.waitForExistence(timeout: 5))
        XCTAssertEqual(savedWeight.value as? String, "20")
        XCTAssertEqual(app.textFields["reps"].firstMatch.value as? String, "10")
    }

    func testFirstUseShowsExerciseEmptyStateAndPickerGuidance() throws {
        let bicepsGroup = app.buttons["muscleGroup.biceps"]
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 10))
        bicepsGroup.tap()

        let searchField = app.searchFields.firstMatch
        XCTAssertFalse(
            searchField.waitForExistence(timeout: 1),
            "The empty state should remain visible until the user opens the exercise catalog."
        )
        let emptyTitle = app.staticTexts.matching(
            NSPredicate(format: "label == 'No exercises yet' OR label == 'Todavía no hay ejercicios'")
        ).firstMatch
        XCTAssertTrue(emptyTitle.waitForExistence(timeout: 5))

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "First-use exercise empty state"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        let addExercise = app.buttons["weekly.emptyState.addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
        addExercise.tap()
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))

        let instruction = app.staticTexts.matching(
            NSPredicate(format: "label == 'Tap exercises to add them.' OR label == 'Toca los ejercicios para agregarlos.'")
        ).firstMatch
        XCTAssertTrue(
            instruction.waitForExistence(timeout: 5),
            "The exercise catalog should explain that tapping an exercise adds it."
        )

        let catalogScreenshot = XCTAttachment(screenshot: app.screenshot())
        catalogScreenshot.name = "Exercise catalog"
        catalogScreenshot.lifetime = .keepAlways
        add(catalogScreenshot)
    }

    func testExercisePickerFiltersByEquipment() throws {
        let chestGroup = app.buttons["muscleGroup.chest"]
        XCTAssertTrue(chestGroup.waitForExistence(timeout: 10))
        chestGroup.tap()

        let emptyStateAdd = app.buttons["weekly.emptyState.addExercise"]
        XCTAssertTrue(emptyStateAdd.waitForExistence(timeout: 5))
        emptyStateAdd.tap()

        let equipmentFilter = app.buttons["weekly.exercisePicker.equipmentFilter"]
        XCTAssertTrue(equipmentFilter.waitForExistence(timeout: 5))
        equipmentFilter.tap()

        let dumbbellOption = app.buttons["weekly.exercisePicker.equipment.Dumbbell"]
        XCTAssertTrue(dumbbellOption.waitForExistence(timeout: 5))
        dumbbellOption.tap()
        XCTAssertTrue(app.buttons["exercise.Dumbbell bench press"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["exercise.Bench press"].exists)
    }
}
