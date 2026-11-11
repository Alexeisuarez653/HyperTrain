import XCTest

final class ProgressUITests: GymAppUITestCase {
    func testProgressChartShowsRecordedExerciseHistory() throws {
        _ = completeWorkout(weight: "20", repetitions: "10")

        let progressTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Progress' OR label == 'Progreso'")
        ).firstMatch
        XCTAssertTrue(progressTab.waitForExistence(timeout: 10))
        progressTab.tap()

        let bicepsGroup = app.buttons["progress.group.biceps"]
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 5))
        bicepsGroup.tap()

        let exerciseRow = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'progress.exercise.'")
        ).firstMatch
        XCTAssertTrue(exerciseRow.waitForExistence(timeout: 5))
        exerciseRow.tap()

        let maxLoadHeading = app.staticTexts.matching(
            NSPredicate(format: "label == 'Max load' OR label == 'Carga máxima'")
        ).firstMatch
        XCTAssertTrue(maxLoadHeading.waitForExistence(timeout: 5))
        let historyHeading = app.staticTexts.matching(
            NSPredicate(format: "label ==[c] 'History' OR label ==[c] 'Historial'")
        ).firstMatch
        XCTAssertTrue(historyHeading.waitForExistence(timeout: 5))

        let chartScreenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        chartScreenshot.name = "progress-max-load-chart-reveal"
        chartScreenshot.lifetime = .keepAlways
        add(chartScreenshot)
    }

    func testProgressInitiallyShowsGroupsAndExpandsExercisesOnSelection() throws {
        let progressTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label == 'Progress' OR label == 'Progreso'")
        ).firstMatch
        XCTAssertTrue(progressTab.waitForExistence(timeout: 10))
        progressTab.tap()

        let barbellCurlLink = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Barbell curl'")
        ).firstMatch
        XCTAssertFalse(
            barbellCurlLink.exists,
            "Progress should initially show muscle-group rows, not every exercise."
        )
        let benchPressLink = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Bench press'")
        ).firstMatch
        XCTAssertFalse(benchPressLink.exists)

        let bicepsGroup = app.buttons["progress.group.biceps"]
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 5))
        bicepsGroup.tap()

        let barbellCurlRow = app.buttons["progress.exercise.Barbell curl"]
        XCTAssertTrue(barbellCurlRow.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Bench press"].exists)
        let expandedRows = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        expandedRows.name = "progress-expanded-exercises"
        expandedRows.lifetime = .keepAlways
        add(expandedRows)

        bicepsGroup.tap()
        let collapsedRow = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: barbellCurlRow
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [collapsedRow], timeout: 5),
            .completed,
            "Collapsing a muscle group should hide its exercise rows."
        )
        bicepsGroup.tap()
        XCTAssertTrue(barbellCurlRow.waitForExistence(timeout: 5))

        barbellCurlRow.tap()
        XCTAssertTrue(
            app.navigationBars["Barbell curl"].waitForExistence(timeout: 5),
            "Selecting a revealed exercise should still open its progress detail."
        )
    }
}
