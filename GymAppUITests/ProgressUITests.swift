import XCTest

final class ProgressUITests: GymAppUITestCase {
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

        barbellCurlRow.tap()
        XCTAssertTrue(
            app.navigationBars["Barbell curl"].waitForExistence(timeout: 5),
            "Selecting a revealed exercise should still open its progress detail."
        )
    }
}
