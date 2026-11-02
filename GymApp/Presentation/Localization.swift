import Foundation
import SwiftUI

private let localizedCatalogMetadata = Set([
    "Legs", "Chest", "Back", "Shoulders", "Triceps", "Biceps",
    "Pierna", "Pecho", "Espalda", "Hombro", "Tríceps", "Bíceps",
    "Barbell", "Bodyweight", "Machine", "Barra", "Peso corporal", "Máquina"
])

func localizedExerciseName(_ exercise: ExerciseDefinition) -> Text {
    exercise.isDefault
        ? Text(LocalizedStringKey(exercise.name))
        : Text(verbatim: exercise.name)
}

func localizedExerciseMetadata(_ exercise: ExerciseDefinition) -> Text {
    if let muscleGroup = exercise.muscleGroup {
        return localizedCatalogLabel(muscleGroup)
    }
    if let equipment = exercise.equipment {
        return localizedCatalogLabel(equipment)
    }
    return Text("Progress history")
}

private func localizedCatalogLabel(_ value: String) -> Text {
    localizedCatalogMetadata.contains(value)
        ? Text(LocalizedStringKey(value))
        : Text(verbatim: value)
}

func localizedRoutineName(_ routineID: UUID?, routines: [Routine]) -> Text {
    guard let routineID,
          let routine = routines.first(where: { $0.id == routineID }) else {
        return Text("Free workout")
    }
    return Text(verbatim: routine.name)
}

func localizedError(_ message: String) -> Text {
    Text(LocalizedStringKey(message))
}

enum AppNumberFormatting {
    static let decimalLocale = Locale(identifier: "en-US")

    static func decimalWeight(_ value: Double, maximumFractionDigits: Int = 2) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(0...maximumFractionDigits))
                .grouping(.never)
                .locale(decimalLocale)
        )
    }

    static func normalizeDecimalInput(_ value: String) -> String {
        value.replacingOccurrences(of: ",", with: ".")
    }
}
