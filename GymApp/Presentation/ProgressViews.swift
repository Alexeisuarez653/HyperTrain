import Charts
import SwiftUI

struct ProgressListView: View {
    @ObservedObject var store: WorkoutStore
    @State private var showingBodyWeight = false

    private var groupsWithExercises: [TrainingMuscleGroup] {
        TrainingMuscleGroup.allCases.filter { group in
            store.data.exercises.contains(where: group.matches)
        }
    }

    private var unassignedExercises: [ExerciseDefinition] {
        store.data.exercises.filter { exercise in
            !TrainingMuscleGroup.allCases.contains { $0.matches(exercise) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(groupsWithExercises) { group in
                    Section(LocalizedStringKey(group.displayName)) {
                        ForEach(store.data.exercises.filter(group.matches)) { exercise in
                            exerciseRow(exercise)
                        }
                    }
                }

                if !unassignedExercises.isEmpty {
                    Section("Other") {
                        ForEach(unassignedExercises) { exercise in
                            exerciseRow(exercise)
                        }
                    }
                }

                Section {
                    Button {
                        showingBodyWeight = true
                    } label: {
                        Label("Log body weight", systemImage: "scalemass")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Progress")
            .sheet(isPresented: $showingBodyWeight) {
                BodyWeightEntryView(store: store)
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func exerciseRow(_ exercise: ExerciseDefinition) -> some View {
        NavigationLink {
            ExerciseProgressView(store: store, exercise: exercise)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                localizedExerciseName(exercise)
                    .font(.headline)
                localizedExerciseMetadata(exercise)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
        }
    }
}

struct ExerciseProgressView: View {
    @ObservedObject var store: WorkoutStore
    let exercise: ExerciseDefinition

    private var points: [ExerciseProgressPoint] {
        store.progress(for: exercise.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    localizedExerciseName(exercise)
                        .font(.largeTitle.bold())
                    Text("Load, volume, and estimated 1RM")
                        .foregroundStyle(.focusedSecondaryText)
                }

                if points.isEmpty {
                    ContentUnavailableView("No completed sets", systemImage: "chart.line.uptrend.xyaxis", description: Text("Complete a set to start building this history."))
                } else {
                    FocusedCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Max load")
                                .font(.headline)
                            Chart {
                                ForEach(points, id: \.sessionID) { point in
                                    LineMark(
                                        x: .value("Date", point.date),
                                        y: .value("Kilograms", point.maxWeightInKilograms)
                                    )
                                    .foregroundStyle(Color.focusedAccent)
                                    PointMark(
                                        x: .value("Date", point.date),
                                        y: .value("Kilograms", point.maxWeightInKilograms)
                                    )
                                    .foregroundStyle(Color.focusedAccent)
                                }
                            }
                            .frame(height: 220)
                            .chartYAxisLabel("kg")
                        }
                    }

                    FocusedSection(title: "History") {
                        ForEach(points.reversed(), id: \.sessionID) { point in
                            FocusedCard {
                                HStack {
                                    Text(point.date, format: .dateTime.month(.abbreviated).day().year())
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 3) {
                                        HStack(spacing: 3) {
                                            Text(point.maxWeightInKilograms, format: .number.precision(.fractionLength(0...1)))
                                            Text("kg")
                                        }
                                        if let estimate = point.estimatedOneRepMaxInKilograms {
                                            HStack(spacing: 3) {
                                                Text("Estimated 1RM")
                                                Text(estimate, format: .number.precision(.fractionLength(0...1)))
                                                Text("kg")
                                            }
                                            .font(.caption)
                                            .foregroundStyle(.focusedSecondaryText)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemBackground))
        .navigationTitle(localizedExerciseName(exercise))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BodyWeightEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    @State private var weightText = ""
    @State private var unit: WeightUnit = .kilograms
    @State private var date = Date.now
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Weight", text: $weightText)
                    .keyboardType(.decimalPad)
                Picker("Unit", selection: $unit) {
                    ForEach(WeightUnit.allCases) { unit in
                        Text(unit.rawValue).tag(unit)
                    }
                }
                DatePicker("Date", selection: $date, displayedComponents: [.date])
                if let errorMessage {
                    localizedError(errorMessage).foregroundStyle(.red)
                }
            }
            .navigationTitle("Body weight")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func save() {
        guard let weight = Double(weightText.replacingOccurrences(of: ",", with: ".")) else {
            errorMessage = "Enter a valid weight."
            return
        }
        do {
            _ = try store.recordBodyWeight(weight: weight, unit: unit, date: date)
            dismiss()
        } catch {
            errorMessage = "Enter a weight greater than zero."
        }
    }
}
