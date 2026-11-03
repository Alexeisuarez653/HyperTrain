import XCTest

final class TrainingHomeUITests: GymAppUITestCase {
    func testTrainingHomeShowsMuscleGroupsWithoutWeekNavigation() throws {
        let chestGroup = app.buttons["muscleGroup.chest"]
        XCTAssertTrue(chestGroup.waitForExistence(timeout: 10))

        let weekNavigation = app.buttons.matching(
            NSPredicate(
                format: "label == 'Previous week' OR label == 'Semana anterior' OR label == 'Next week' OR label == 'Semana siguiente'"
            )
        ).firstMatch
        XCTAssertFalse(
            weekNavigation.exists,
            "Train should keep today's date and muscle groups without a week selector; Calendar owns date navigation."
        )

        let weekTitle = app.staticTexts.matching(
            NSPredicate(format: "label == 'This week' OR label == 'Esta semana'")
        ).firstMatch
        XCTAssertFalse(
            weekTitle.exists,
            "Train should not label the summary with a selectable week."
        )
    }
}
