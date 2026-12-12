import XCTest

final class WorkoutMotivationUITests: GymAppUITestCase {
    func testWorkoutMotivationAndCompletionFlow() throws {
        let startScreen = openWorkoutStartScreen()
        let readyHeading = startScreen.heading
        XCTAssertTrue(readyHeading.waitForExistence(timeout: 5))
        XCTAssertFalse(readyHeading.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

        let beginMotivation = startScreen.beginButton
        XCTAssertTrue(beginMotivation.waitForExistence(timeout: 5))
        beginMotivation.tap()

        let weightField = app.textFields["kg"].firstMatch
        XCTAssertTrue(weightField.waitForExistence(timeout: 5))
        weightField.tap()
        weightField.typeText("20")

        let repetitionsField = app.textFields["reps"].firstMatch
        XCTAssertTrue(repetitionsField.waitForExistence(timeout: 5))
        repetitionsField.tap()
        repetitionsField.typeText("10")

        let completeSet = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'set.complete.'")).firstMatch
        XCTAssertTrue(completeSet.waitForExistence(timeout: 5))
        completeSet.tap()

        let finishWorkout = app.buttons["workout.finishWorkout"]
        XCTAssertTrue(finishWorkout.waitForExistence(timeout: 5))
        finishWorkout.tap()

        let completionHeadline = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'entrenamiento'")).firstMatch
        XCTAssertTrue(completionHeadline.waitForExistence(timeout: 10))
        let summary = app.descendants(matching: .any)["completion.summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        let summaryLabel = summary.label.lowercased()
        XCTAssertTrue(summaryLabel.contains("200"), "Expected 20 kg × 10 reps to produce 200 kg of volume: \(summary.label)")
        XCTAssertTrue(summaryLabel.contains("1"), "Expected a completed exercise and set: \(summary.label)")
        XCTAssertTrue(summaryLabel.contains("volume") || summaryLabel.contains("volumen"), "Expected a volume label: \(summary.label)")
        let localizedHeadline = summaryLabel.contains("volumen") ? "¡Entrenamiento completado!" : "Workout complete!"
        XCTAssertTrue(app.staticTexts[localizedHeadline].waitForExistence(timeout: 5), "The completion heading should match the summary language.")
        let doneButton = app.buttons["completion.done"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: 5))
        if !doneButton.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(doneButton.isHittable)

        let completionScreenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        completionScreenshot.name = "completion-screen"
        completionScreenshot.lifetime = .keepAlways
        add(completionScreenshot)

        app.buttons["completion.done"].tap()
    }

    func testWorkoutStartGatePrecedesEditor() throws {
        let startScreen = openWorkoutStartScreen()
        let immediateScreenText = try recognizedText(in: XCUIScreen.main.screenshot().image)
        let normalizedScreenText = normalizedText(immediateScreenText.joined(separator: " "))

        XCTAssertTrue(
            normalizedScreenText.contains("begin workout") || normalizedScreenText.contains("empezar entrenamiento"),
            "Expected the visible Begin workout screen, but OCR found: \(immediateScreenText)"
        )
        XCTAssertFalse(
            normalizedScreenText.contains("kg") || normalizedScreenText.contains("reps"),
            "Workout weight/repetition inputs appeared before the Begin workout screen: \(immediateScreenText)"
        )
        XCTAssertTrue(startScreen.beginButton.waitForExistence(timeout: 5))
    }

    func testReadyToTrainHeadingIsVisible() throws {
        let startScreen = openWorkoutStartScreen()
        XCTAssertTrue(startScreen.beginButton.waitForExistence(timeout: 5))
        XCTAssertTrue(
            containsVisibleHeadingPrefix(in: ["RReadyttottz"]),
            "The heading matcher should tolerate OCR duplicating its first character."
        )
        let startPhrase = app.descendants(matching: .any)["motivation.startPhrase"]
        XCTAssertTrue(startPhrase.waitForExistence(timeout: 5))
        let phraseRegionOfInterest = CGRect(x: 0.05, y: 0.38, width: 0.9, height: 0.11)
        let headingRegionOfInterest = CGRect(x: 0.05, y: 0.49, width: 0.9, height: 0.1)
        Thread.sleep(forTimeInterval: 2.5)

        let initialScreenshot = XCUIScreen.main.screenshot()
        let initialHeadingText = try recognizedText(
            in: initialScreenshot.image,
            regionOfInterest: headingRegionOfInterest
        )
        XCTAssertTrue(
            containsVisibleHeadingPrefix(in: initialHeadingText),
            "Expected a visible localized heading fragment during typing, but regional OCR found: \(initialHeadingText)"
        )
        let initialPhraseText = try recognizedText(
            in: initialScreenshot.image,
            regionOfInterest: phraseRegionOfInterest
        )
        let normalizedInitialPhrase = normalizedText(initialPhraseText.joined(separator: " "))
        let phrasePrefix = normalizedInitialPhrase
            .split(separator: " ")
            .prefix(3)
            .joined(separator: " ")
        XCTAssertFalse(
            phrasePrefix.isEmpty,
            "Expected the motivational phrase in its screen region, but OCR found: \(initialPhraseText)"
        )
        let initialAttachment = XCTAttachment(screenshot: initialScreenshot)
        initialAttachment.name = "ready-to-train-typing-start"
        initialAttachment.lifetime = .keepAlways
        add(initialAttachment)

        Thread.sleep(forTimeInterval: 4.0)
        let progressedScreenshot = XCUIScreen.main.screenshot()
        let progressedScreenText = try recognizedText(in: progressedScreenshot.image)
        let normalizedProgressedText = normalizedText(progressedScreenText.joined(separator: " "))
        let progressedHeadingText = try recognizedText(
            in: progressedScreenshot.image,
            regionOfInterest: headingRegionOfInterest
        )
        XCTAssertTrue(
            containsVisibleHeadingPrefix(in: progressedHeadingText),
            "Expected a visible localized heading fragment during the typing/erasing cycle, but regional OCR found: \(progressedHeadingText)"
        )
        XCTAssertTrue(
            normalizedProgressedText.contains("begin workout") || normalizedProgressedText.contains("empezar entrenamiento"),
            "Expected Begin workout to remain visible during the heading animation, but OCR found: \(progressedScreenText)"
        )
        XCTAssertTrue(startScreen.beginButton.isHittable, "Begin workout should remain tappable during the heading animation.")
        XCTAssertTrue(startPhrase.isHittable, "The motivational phrase should remain visible during the heading animation.")
        let progressedPhraseText = try recognizedText(
            in: progressedScreenshot.image,
            regionOfInterest: phraseRegionOfInterest
        )
        let normalizedProgressedPhrase = normalizedText(progressedPhraseText.joined(separator: " "))
        XCTAssertTrue(
            normalizedProgressedPhrase.contains(phrasePrefix),
            "Expected the same motivational phrase to remain in its screen region, but OCR found: \(progressedPhraseText)"
        )

        let progressedAttachment = XCTAttachment(screenshot: progressedScreenshot)
        progressedAttachment.name = "ready-to-train-typing-progressed"
        progressedAttachment.lifetime = .keepAlways
        add(progressedAttachment)
    }
}
