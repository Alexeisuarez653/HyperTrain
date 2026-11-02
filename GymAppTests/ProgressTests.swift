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

    func testDecimalWeightFormattingUsesPeriodWhileSpanishDateLocaleRemainsEsAR() {
        XCTAssertEqual(AppLanguage.spanish.localeIdentifier, "es-AR")
        XCTAssertEqual(
            AppNumberFormatting.decimalWeight(2.5, maximumFractionDigits: 1),
            "2.5"
        )
        XCTAssertEqual(AppNumberFormatting.normalizeDecimalInput("2,5"), "2.5")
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
            completedAt: Date(timeIntervalSince1970: 1_700_000_100),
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

    func testWeeklyMuscleGroupCountIncludesOnlyCompletedSessionsInSelectedWeek() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        let weekDate = calendar.date(from: DateComponents(year: 2024, month: 1, day: 3))!
        let shoulder = ExerciseDefinition(name: "Shoulder press", muscleGroup: "Chest")
        let back = ExerciseDefinition(name: "Pullover", muscleGroup: "Back")
        let sessions = [
            WorkoutSession(date: calendar.date(from: DateComponents(year: 2024, month: 1, day: 2))!, completedAt: weekDate,
                           exercises: [WorkoutExerciseLog(exerciseID: shoulder.id, sets: [LoggedSet(setNumber: 1, weight: 20, repetitions: 8)])]),
            WorkoutSession(date: calendar.date(from: DateComponents(year: 2024, month: 1, day: 4))!,
                           exercises: [WorkoutExerciseLog(exerciseID: shoulder.id, sets: [LoggedSet(setNumber: 1, weight: 20, repetitions: 8)])]),
            WorkoutSession(date: calendar.date(from: DateComponents(year: 2024, month: 1, day: 5))!, completedAt: weekDate,
                           exercises: [WorkoutExerciseLog(exerciseID: back.id, sets: [LoggedSet(setNumber: 1, weight: 30, repetitions: 8)])]),
            WorkoutSession(date: calendar.date(from: DateComponents(year: 2024, month: 1, day: 9))!, completedAt: weekDate,
                           exercises: [WorkoutExerciseLog(exerciseID: shoulder.id, sets: [LoggedSet(setNumber: 1, weight: 20, repetitions: 8)])])
        ]

        let count = TrainingMuscleGroup.shoulders.weeklyWorkoutCount(
            sessions: sessions,
            exercises: [shoulder, back],
            weekContaining: weekDate,
            calendar: calendar
        )

        XCTAssertEqual(count, 1)
    }

    func testShoulderPressBelongsToShouldersEvenIfLegacyCategorySaysChest() {
        let shoulderPress = ExerciseDefinition(name: "Shoulder press", muscleGroup: "Chest")
        let overheadPress = ExerciseDefinition(name: "Overhead press", muscleGroup: "Chest")

        XCTAssertEqual(TrainingMuscleGroup.allCases.map(\.displayName), ["Pierna", "Pecho", "Espalda", "Hombro", "Bíceps", "Tríceps"])
        XCTAssertTrue(TrainingMuscleGroup.shoulders.matches(shoulderPress))
        XCTAssertFalse(TrainingMuscleGroup.chest.matches(shoulderPress))
        XCTAssertTrue(TrainingMuscleGroup.shoulders.matches(overheadPress))
        XCTAssertFalse(TrainingMuscleGroup.chest.matches(overheadPress))
    }

    func testBicepsExercisesMatchTheNewMuscleGroup() {
        let english = ExerciseDefinition(name: "Barbell curl", muscleGroup: "Biceps")
        let spanish = ExerciseDefinition(name: "Curl de Bíceps", muscleGroup: "Bíceps")

        XCTAssertTrue(TrainingMuscleGroup.biceps.matches(english))
        XCTAssertTrue(TrainingMuscleGroup.biceps.matches(spanish))
        XCTAssertFalse(TrainingMuscleGroup.triceps.matches(english))
    }

    func testCalendarMonthGridPadsLeapMonthUsingFirstWeekday() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        let february = calendar.date(from: DateComponents(year: 2024, month: 2, day: 15))!

        let weeks = CalendarMonthGrid.weeks(containing: february, calendar: calendar)
        let dates = weeks.flatMap { $0 }.compactMap { $0 }

        XCTAssertEqual(weeks.count, 5)
        XCTAssertTrue(weeks.allSatisfy { $0.count == 7 })
        XCTAssertNil(weeks[0][0])
        XCTAssertEqual(weeks[0][3], calendar.date(from: DateComponents(year: 2024, month: 2, day: 1)))
        XCTAssertEqual(weeks[4][3], calendar.date(from: DateComponents(year: 2024, month: 2, day: 29)))
        XCTAssertEqual(dates.count, 29)
    }

    func testTrainingCalendarDayStateSeparatesTrainingTodayAndUntrained() {
        XCTAssertEqual(TrainingCalendarDayState.resolve(isTrained: true, isToday: false), .trained)
        XCTAssertEqual(TrainingCalendarDayState.resolve(isTrained: false, isToday: false), .untrained)
        XCTAssertEqual(TrainingCalendarDayState.resolve(isTrained: false, isToday: true), .today)
        XCTAssertEqual(TrainingCalendarDayState.resolve(isTrained: true, isToday: true), .trainedToday)

        let weightOnlyDay = CalendarDaySummary(
            date: Date(timeIntervalSince1970: 1_700_000_000),
            workoutCount: 0,
            bodyWeightCount: 1
        )
        XCTAssertEqual(TrainingCalendarDayState.resolve(summary: weightOnlyDay, isToday: false), .untrained)
    }

    func testCalendarSummaryExcludesIncompleteWorkout() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = calendar.date(from: DateComponents(year: 2024, month: 1, day: 10))!
        let session = WorkoutSession(date: day)

        let summary = ProgressCalculator.calendarSummary(
            sessions: [session],
            bodyWeightRecords: [],
            from: day,
            through: day,
            calendar: calendar
        )

        XCTAssertEqual(summary, [CalendarDaySummary(date: day, workoutCount: 0, bodyWeightCount: 0)])
    }

    func testCalendarSummaryGroupsWorkoutAndBodyWeightByPhoneDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = calendar.date(from: DateComponents(year: 2024, month: 1, day: 10))!
        let later = calendar.date(byAdding: .hour, value: 14, to: day)!
        let exerciseID = UUID()
        let session = WorkoutSession(
            date: later,
            completedAt: later,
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
