import XCTest

final class CalendarHistoryUITests: GymAppUITestCase {
    func testCompletedTestWorkoutDoesNotPersistAcrossRelaunch() throws {
        completeWorkout()

        let calendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 5))
        calendarTab.tap()

        let today = Calendar.current.component(.day, from: Date())
        let trainedTodayButton = app.buttons["calendar.day.\(today).trainedToday"]
        XCTAssertTrue(trainedTodayButton.waitForExistence(timeout: 5))

        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()

        let relaunchedCalendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(relaunchedCalendarTab.waitForExistence(timeout: 10))
        relaunchedCalendarTab.tap()

        let emptyState = app.descendants(matching: .any)["calendar.activity.emptyState"]
        XCTAssertTrue(
            emptyState.waitForExistence(timeout: 5),
            "A completed workout created in UI-test mode must not appear after relaunch."
        )
    }

    func testCalendarShowsCustomMonthGrid() throws {
        let calendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 10))
        calendarTab.tap()

        let monthGrid = app.descendants(matching: .any)["calendar.monthGrid"]
        XCTAssertTrue(monthGrid.waitForExistence(timeout: 5))
        let monthTitle = app.staticTexts["calendar.monthTitle"]
        let previousMonth = app.buttons["calendar.previousMonth"]
        let nextMonth = app.buttons["calendar.nextMonth"]
        XCTAssertTrue(monthTitle.exists)
        XCTAssertTrue(previousMonth.exists)
        XCTAssertTrue(nextMonth.exists)

        let initialMonth = monthTitle.label
        nextMonth.tap()
        let advancedMonth = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label != %@", initialMonth),
            object: monthTitle
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [advancedMonth], timeout: 3),
            .completed,
            "Next month must advance the grid title."
        )

        previousMonth.tap()
        let restoredMonth = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", initialMonth),
            object: monthTitle
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [restoredMonth], timeout: 3),
            .completed,
            "Previous month must return to the original month."
        )

        let today = Calendar.current.component(.day, from: Date())
        let untrainedDay = today == 1 ? 2 : 1
        let todayButton = app.buttons["calendar.day.\(today).today"]
        let untrainedButton = app.buttons["calendar.day.\(untrainedDay).untrained"]
        XCTAssertTrue(todayButton.exists)
        XCTAssertTrue(untrainedButton.exists)
        XCTAssertFalse((todayButton.value as? String ?? "").isEmpty)
        XCTAssertFalse((untrainedButton.value as? String ?? "").isEmpty)
        XCTAssertGreaterThan(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'calendar.day.'")).count,
            0
        )
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "calendar-month-grid"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testCompletedWorkoutIsHighlightedAsTrainedToday() throws {
        completeWorkout()

        let calendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 5))
        calendarTab.tap()

        let today = Calendar.current.component(.day, from: Date())
        let trainedTodayButton = app.buttons["calendar.day.\(today).trainedToday"]
        XCTAssertTrue(
            trainedTodayButton.waitForExistence(timeout: 5),
            "A completed workout today should expose the combined trained-and-today state."
        )
        XCTAssertFalse((trainedTodayButton.value as? String ?? "").isEmpty)
    }

    func testBackFromCalendarWorkoutReturnsToCalendarAfterOneTap() throws {
        completeWorkout()
        completeWorkout()

        let calendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 5))
        calendarTab.tap()

        let calendarWorkouts = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'calendar.workout.'")
        )
        XCTAssertGreaterThanOrEqual(calendarWorkouts.count, 2, "Both same-day workouts should be listed in Calendar.")
        XCTAssertTrue(calendarWorkouts.firstMatch.label.contains("Bíceps"))
        calendarWorkouts.firstMatch.tap()
        XCTAssertTrue(app.buttons["workout.deleteWorkout"].waitForExistence(timeout: 5))

        let backButton = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(backButton.waitForExistence(timeout: 5))
        backButton.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["calendar.monthGrid"].waitForExistence(timeout: 5),
            "A single Back action from a Calendar workout must return to Calendar, not another workout."
        )
    }

    func testCalendarActivityFollowsTheSelectedAppLanguage() throws {
        app.terminate()
        app.launchArguments = ["--ui-testing", "-preferredAppLanguage", "en"]
        app.launch()

        completeWorkout()

        let calendarTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Calendar' OR label == 'Calendario'")
        ).firstMatch
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 10))
        calendarTab.tap()

        let workoutRows = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'calendar.workout.'")
        )
        let firstRow = workoutRows.firstMatch
        XCTAssertTrue(firstRow.waitForExistence(timeout: 10))
        XCTAssertTrue(
            firstRow.label.contains("Biceps"),
            "Calendar history must follow the selected app language. Row label: \(firstRow.label)"
        )
        XCTAssertFalse(
            firstRow.label.contains("Bíceps"),
            "Calendar history must not keep the language the workout was recorded in. Row label: \(firstRow.label)"
        )
    }
}
