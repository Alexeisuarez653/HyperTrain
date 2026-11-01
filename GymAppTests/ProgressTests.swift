import Foundation
import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

final class ProgressTests: XCTestCase {
    func testAppLanguageSupportsEnglishAndSpanishWithSpanishFallback() {
        XCTAssertEqual(AppLanguage.allCases, [.spanish, .english])
        XCTAssertEqual(AppLanguage.defaultLanguage, .spanish)
        XCTAssertEqual(AppLanguage.resolve("en"), .english)
        XCTAssertEqual(AppLanguage.resolve("unknown"), .spanish)
        XCTAssertEqual(AppLanguage.spanish.localeIdentifier, "es-AR")
        XCTAssertEqual(AppLanguage.english.localeIdentifier, "en")
    }

    func testEpleyOneRepMaxUsesCompletedSetLoadAndRepetitions() {
        let estimate = ProgressCalculator.estimatedOneRepMax(weight: 80, repetitions: 8)

        XCTAssertEqual(estimate ?? 0, 101.333333, accuracy: 0.0001)
    }

    func testOneRepMaxRejectsUnsupportedRepetitionRange() {
        XCTAssertNil(ProgressCalculator.estimatedOneRepMax(weight: 80, repetitions: 0))
        XCTAssertNil(ProgressCalculator.estimatedOneRepMax(weight: 80, repetitions: 11))
        XCTAssertNil(ProgressCalculator.estimatedOneRepMax(weight: 0, repetitions: 5))
    }

    func testExerciseProgressReportsMaxWeightVolumeAndEstimatedMax() {
        let exerciseID = UUID()
        let session = WorkoutSession(
            date: Date(timeIntervalSince1970: 1_700_000_000),
            exercises: [WorkoutExerciseLog(
                exerciseID: exerciseID,
                sets: [
                    LoggedSet(setNumber: 1, weight: 80, repetitions: 8, completed: true),
                    LoggedSet(setNumber: 2, weight: 70, repetitions: 5, completed: true),
                    LoggedSet(setNumber: 3, weight: nil, repetitions: nil, completed: false)
                ]
            )]
        )

        let points = ProgressCalculator.exerciseProgress(sessions: [session], exerciseID: exerciseID)

        XCTAssertEqual(points.count, 1)
        XCTAssertEqual(points[0].maxWeightInKilograms, 80, accuracy: 0.0001)
        XCTAssertEqual(points[0].totalVolumeInKilograms, 990, accuracy: 0.0001)
        XCTAssertEqual(points[0].estimatedOneRepMaxInKilograms ?? 0, 101.333333, accuracy: 0.0001)
    }

    func testCalendarSummaryGroupsWorkoutAndBodyWeightByPhoneDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = calendar.date(from: DateComponents(year: 2024, month: 1, day: 10))!
        let later = calendar.date(byAdding: .hour, value: 14, to: day)!
        let exerciseID = UUID()
        let session = WorkoutSession(
            date: later,
            exercises: [WorkoutExerciseLog(exerciseID: exerciseID)]
        )
        let bodyWeight = BodyWeightRecord(weight: 75, date: later)

        let summary = ProgressCalculator.calendarSummary(
            sessions: [session],
            bodyWeightRecords: [bodyWeight],
            from: day,
            through: day,
            calendar: calendar
        )

        XCTAssertEqual(summary, [CalendarDaySummary(date: day, workoutCount: 1, bodyWeightCount: 1)])
    }
}
