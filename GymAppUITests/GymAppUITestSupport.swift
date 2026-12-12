import UIKit
import Vision
import XCTest

class GymAppUITestCase: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
    }

    func openWorkoutStartScreen() -> (
        bicepsGroup: XCUIElement,
        heading: XCUIElement,
        beginButton: XCUIElement
    ) {
        let bicepsGroup = app.buttons["muscleGroup.biceps"]
        XCTAssertTrue(bicepsGroup.waitForExistence(timeout: 10))
        bicepsGroup.tap()
        ensureWeeklyWorkoutIsStartable()

        let startWorkout = app.buttons["weekly.startWorkout"]
        XCTAssertTrue(startWorkout.waitForExistence(timeout: 5))
        startWorkout.tap()

        return (
            bicepsGroup,
            app.descendants(matching: .any)["motivation.readyToTrain"],
            app.buttons["motivation.beginWorkout"]
        )
    }

    func openWorkoutStartScreen(group: String) {
        let groupButton = app.buttons["muscleGroup.\(group)"]
        XCTAssertTrue(groupButton.waitForExistence(timeout: 10))
        groupButton.tap()
        ensureWeeklyWorkoutIsStartable()

        let startWorkout = app.buttons["weekly.startWorkout"]
        XCTAssertTrue(startWorkout.waitForExistence(timeout: 5))
        startWorkout.tap()
    }

    func leaveWorkout() {
        let backButton = app.navigationBars.buttons.element(boundBy: 0)
        XCTAssertTrue(backButton.waitForExistence(timeout: 5))
        backButton.tap()
    }

    private func ensureWeeklyWorkoutIsStartable() {
        let startWorkout = app.buttons["weekly.startWorkout"]
        guard !startWorkout.waitForExistence(timeout: 2) else { return }

        let searchField = app.searchFields.firstMatch
        if !searchField.waitForExistence(timeout: 2) {
            let emptyStateAdd = app.buttons["weekly.emptyState.addExercise"]
            if emptyStateAdd.waitForExistence(timeout: 2) {
                emptyStateAdd.tap()
            } else {
                let addExercise = app.buttons["weekly.addExercise"]
                XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
                addExercise.tap()
            }
            XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        }

        let availableExercise = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'exercise.'")
        ).firstMatch
        XCTAssertTrue(availableExercise.waitForExistence(timeout: 5))
        availableExercise.tap()
        closeExercisePicker()

        XCTAssertTrue(startWorkout.waitForExistence(timeout: 5))
    }

    @discardableResult
    func completeWorkout(weight: String = "20", repetitions: String = "10") -> XCUIElement {
        let startScreen = openWorkoutStartScreen()
        XCTAssertTrue(startScreen.heading.waitForExistence(timeout: 5))
        XCTAssertFalse(startScreen.heading.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertTrue(startScreen.beginButton.waitForExistence(timeout: 5))
        startScreen.beginButton.tap()

        let weightField = app.textFields["kg"].firstMatch
        XCTAssertTrue(weightField.waitForExistence(timeout: 5))
        weightField.tap()
        weightField.typeText(weight)

        let repetitionsField = app.textFields["reps"].firstMatch
        XCTAssertTrue(repetitionsField.waitForExistence(timeout: 5))
        repetitionsField.tap()
        repetitionsField.typeText(repetitions)

        let completeSet = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'set.complete.'")).firstMatch
        XCTAssertTrue(completeSet.waitForExistence(timeout: 5))
        completeSet.tap()

        let finishWorkout = app.buttons["workout.finishWorkout"]
        XCTAssertTrue(finishWorkout.waitForExistence(timeout: 5))
        finishWorkout.tap()

        let completionHeadline = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] 'entrenamiento' OR label CONTAINS[c] 'workout complete'")
        ).firstMatch
        XCTAssertTrue(completionHeadline.waitForExistence(timeout: 10))
        let completionDone = app.buttons["completion.done"]
        XCTAssertTrue(completionDone.waitForExistence(timeout: 5))
        completionDone.tap()

        return startScreen.bicepsGroup
    }

    func recognizedText(in image: UIImage, regionOfInterest: CGRect? = nil) throws -> [String] {
        guard let cgImage = image.cgImage else {
            XCTFail("Could not obtain the simulator screenshot image.")
            return []
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        if let regionOfInterest {
            request.regionOfInterest = regionOfInterest
        }
        try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        return request.results?.compactMap { $0.topCandidates(1).first?.string } ?? []
    }

    func normalizedText(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    func containsVisibleHeadingPrefix(in recognizedText: [String]) -> Bool {
        recognizedText.contains { text in
            guard let firstToken = normalizedText(text).split(separator: " ").first else {
                return false
            }
            var fragment = String(firstToken)
            guard fragment.count >= 3 else { return false }
            while fragment.count > 1, fragment.first == fragment.dropFirst().first {
                fragment.removeFirst()
            }
            if fragment == "readl" {
                fragment = "ready"
            }
            return ["ready", "listo"].contains { prefix in
                prefix.hasPrefix(fragment) || fragment.hasPrefix(prefix)
            }
        }
    }

    func cancelDestructiveConfirmation() {
        let cancelButton = app.buttons["workout.cancelDestructiveAction"]
        if cancelButton.waitForExistence(timeout: 1) {
            cancelButton.tap()
            return
        }

        let confirmationPopover = app.popovers.firstMatch
        XCTAssertTrue(
            confirmationPopover.waitForExistence(timeout: 5),
            "Expected a destructive confirmation or its explicit Cancel action. Hierarchy:\n\(app.debugDescription)"
        )
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.4)).tap()
        XCTAssertFalse(
            confirmationPopover.waitForExistence(timeout: 1),
            "Tapping outside the confirmation popover should dismiss it."
        )
    }

    func closeExercisePicker() {
        let pickerCancel = app.buttons["weekly.exercisePicker.cancel"]
        let keyboardSearch = app.keyboards.buttons["Search"]
        if keyboardSearch.exists {
            keyboardSearch.tap()
        }

        if !pickerCancel.isHittable {
            let searchDismissButton = app.navigationBars.buttons.matching(
                NSPredicate(format: "label == 'Cancel' OR label == 'Close' OR label == 'Cancelar' OR label == 'Cerrar'")
            ).firstMatch
            XCTAssertTrue(
                searchDismissButton.waitForExistence(timeout: 5),
                "Expected a search navigation bar dismissal button. Hierarchy:\n\(app.debugDescription)"
            )
            searchDismissButton.tap()
        }

        XCTAssertTrue(pickerCancel.waitForExistence(timeout: 5))
        XCTAssertTrue(pickerCancel.isHittable)
        pickerCancel.tap()
    }
}
