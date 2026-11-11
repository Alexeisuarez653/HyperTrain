import Charts
import SwiftUI

struct ProgressListView: View {
    @ObservedObject var store: WorkoutStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingBodyWeight = false
    @State private var expandedGroupIDs = Set<String>()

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
                    let exercises = store.data.exercises.filter(group.matches)
                    groupDisclosureRow(
                        title: LocalizedStringKey(group.displayName),
                        id: group.rawValue,
                        exercises: exercises
                    )
                    if expandedGroupIDs.contains(group.rawValue) {
                        ForEach(exercises) { exercise in
                            exerciseRow(exercise)
                                .transition(FocusedMotion.verticalRow(reduceMotion: reduceMotion))
                        }
                    }
                }

                if !unassignedExercises.isEmpty {
                    groupDisclosureRow(title: "Other", id: "other", exercises: unassignedExercises)
                    if expandedGroupIDs.contains("other") {
                        ForEach(unassignedExercises) { exercise in
                            exerciseRow(exercise)
                                .transition(FocusedMotion.verticalRow(reduceMotion: reduceMotion))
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

    private func groupDisclosureRow(
        title: LocalizedStringKey,
        id: String,
        exercises: [ExerciseDefinition]
    ) -> some View {
        let isExpanded = expandedGroupIDs.contains(id)
        return Button {
            withAnimation(FocusedMotion.layout(reduceMotion: reduceMotion)) {
                if isExpanded {
                    expandedGroupIDs.remove(id)
                } else {
                    expandedGroupIDs.insert(id)
                }
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                    HStack(spacing: 4) {
                        Text(exercises.count, format: .number)
                        Text(LocalizedStringKey(exercises.count == 1 ? "exercise in this group" : "exercises in this group"))
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("progress.group.\(id)")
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
        .accessibilityIdentifier("progress.exercise.\(exercise.name)")
    }
}

struct ExerciseProgressView: View {
    @ObservedObject var store: WorkoutStore
    let exercise: ExerciseDefinition
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var maxLoadChartVisible = false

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
                            .opacity(maxLoadChartVisible ? 1 : 0)
                            .onAppear {
                                guard !maxLoadChartVisible else { return }
                                withAnimation(FocusedMotion.feedback(reduceMotion: reduceMotion)) {
                                    maxLoadChartVisible = true
                                }
                            }
                            .chartYAxis {
                                AxisMarks {
                                    AxisValueLabel(
                                        format: FloatingPointFormatStyle<Double>.number
                                            .precision(.fractionLength(0...1))
                                            .grouping(.never)
                                            .locale(AppNumberFormatting.decimalLocale)
                                    )
                                }
                            }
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
                                            Text(AppNumberFormatting.decimalWeight(point.maxWeightInKilograms, maximumFractionDigits: 1))
                                            Text("kg")
                                        }
                                        if let estimate = point.estimatedOneRepMaxInKilograms {
                                            HStack(spacing: 3) {
                                                Text("Estimated 1RM")
                                                Text(AppNumberFormatting.decimalWeight(estimate, maximumFractionDigits: 1))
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
                TextField("Weight", text: weightTextBinding)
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

    private var weightTextBinding: Binding<String> {
        Binding(
            get: { weightText },
            set: { weightText = AppNumberFormatting.normalizeDecimalInput($0) }
        )
    }

    private func save() {
        guard let weight = Double(AppNumberFormatting.normalizeDecimalInput(weightText)) else {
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
