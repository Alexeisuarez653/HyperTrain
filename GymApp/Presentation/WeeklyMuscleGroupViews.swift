import SwiftUI

struct WeeklyMuscleGroupSummaryView: View {
    @ObservedObject var store: WorkoutStore
    let onOpenWorkout: (UUID, Bool) -> Void

    @State private var selectedWeekStart = Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
    @State private var selectedGroup: TrainingMuscleGroup?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    private var calendar: Calendar { .current }
    private var weekInterval: DateInterval? { calendar.dateInterval(of: .weekOfYear, for: selectedWeekStart) }
    private var isCurrentWeek: Bool {
        calendar.dateInterval(of: .weekOfYear, for: .now)?.start == weekInterval?.start
    }

    var body: some View {
        FocusedSection(title: "Weekly training") {
            VStack(spacing: 14) {
                HStack {
                    Button {
                        moveWeek(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Previous week")

                    Spacer()
                    weekTitle
                        .font(.headline)
                    Spacer()

                    Button {
                        moveWeek(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .frame(width: 44, height: 44)
                    }
                    .disabled(isCurrentWeek)
                    .accessibilityLabel("Next week")
                }

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(TrainingMuscleGroup.allCases) { group in
                        let count = group.weeklyWorkoutCount(
                            sessions: store.data.workoutSessions,
                            exercises: store.data.exercises,
                            weekContaining: selectedWeekStart,
                            calendar: calendar
                        )
                        Button {
                            selectedGroup = group
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(LocalizedStringKey(group.displayName))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                summary(for: count)
                                    .font(.subheadline)
                                    .foregroundStyle(count > 0 ? Color.focusedAccent : Color.focusedSecondaryText)
                            }
                            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                            .padding(.horizontal, 14)
                            .background(Color.focusedSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("muscleGroup.\(group.rawValue)")
                        .accessibilityHint("View workouts and routines for this muscle group")
                    }
                }
            }
        }
        .sheet(item: $selectedGroup) { group in
            MuscleGroupWeekView(
                store: store,
                group: group,
                weekStart: selectedWeekStart,
                onOpenWorkout: { sessionID, showsMotivation in
                    selectedGroup = nil
                    onOpenWorkout(sessionID, showsMotivation)
                }
            )
        }
    }

    @ViewBuilder
    private var weekTitle: some View {
        if isCurrentWeek || weekInterval == nil {
            Text("This week")
        } else if let weekInterval {
            HStack(spacing: 4) {
                Text(weekInterval.start, format: .dateTime.day().month(.abbreviated))
                Text("–")
                Text(weekInterval.end.addingTimeInterval(-1), format: .dateTime.day().month(.abbreviated))
            }
        }
    }

    @ViewBuilder
    private func summary(for count: Int) -> some View {
        if count == 0 {
            Text("Not trained")
        } else {
            HStack(spacing: 4) {
                Text(count, format: .number)
                Text(count == 1 ? "Session" : "Sessions")
            }
        }
    }

    private func moveWeek(by amount: Int) {
        guard let next = calendar.date(byAdding: .weekOfYear, value: amount, to: selectedWeekStart) else { return }
        selectedWeekStart = next
    }
}

private struct MuscleGroupWeekView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    @State private var startError: String?
    @State private var showingAddExercise = false
    @State private var showingRemoveExercise = false
    let group: TrainingMuscleGroup
    let weekStart: Date
    let onOpenWorkout: (UUID, Bool) -> Void

    private var sessions: [WorkoutSession] {
        group.sessions(
            in: store.data.workoutSessions,
            exercises: store.data.exercises,
            weekContaining: weekStart
        )
    }

    private var exercises: [ExerciseDefinition] {
        store.weeklyExercises(for: group, weekContaining: weekStart)
    }

    private var exercisePickerOptions: [ExerciseDefinition] {
        let selectedIDs = Set(exercises.map(\.id))
        let allMatchingExercises = store.data.exercises
            .filter(group.matches)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        guard store.hasWeeklyRoutine(for: group, weekContaining: weekStart) else {
            return allMatchingExercises
        }
        return allMatchingExercises.filter { !selectedIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                if exercises.isEmpty {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "figure.strengthtraining.traditional")
                                .font(.title2)
                                .foregroundStyle(Color.focusedAccent)
                                .frame(width: 56, height: 56)
                                .background(
                                    Color.focusedSurface,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                                .accessibilityHidden(true)

                            Text("No exercises yet")
                                .font(.headline)

                            Text("Add exercises to build this week's workout.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                            Button {
                                showingAddExercise = true
                            } label: {
                                Label("Add exercise", systemImage: "plus")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(AccentButtonStyle())
                            .accessibilityIdentifier("weekly.emptyState.addExercise")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } else {
                    Section("Exercises") {
                        ForEach(exercises) { exercise in
                            localizedExerciseName(exercise)
                        }
                    }

                    Section("This week's workout") {
                        if let latestSession = sessions.first {
                            Button {
                                openWorkout(latestSession, showsMotivation: false)
                            } label: {
                                Label("Edit workout", systemImage: "pencil")
                                    .frame(maxWidth: .infinity)
                            }
                            .accessibilityIdentifier("weekly.editWorkout")

                            Button {
                                startWorkout()
                            } label: {
                                Label("Start another workout", systemImage: "play.fill")
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                            }
                            .listRowBackground(Color.focusedAccent)
                            .accessibilityIdentifier("weekly.startWorkout")
                        } else {
                            Button {
                                startWorkout()
                            } label: {
                                Label("Start workout", systemImage: "play.fill")
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                            }
                            .listRowBackground(Color.focusedAccent)
                            .accessibilityIdentifier("weekly.startWorkout")
                        }
                    }
                }

                if !sessions.isEmpty || !exercises.isEmpty {
                    Section("Workouts") {
                        if sessions.isEmpty {
                            Text("No workouts for this group this week.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(sessions) { session in
                                VStack(alignment: .leading, spacing: 4) {
                                    routineName(for: session)
                                        .font(.headline)
                                    Text(session.date, format: .dateTime.weekday(.wide).day().month(.wide))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .navigationTitle(LocalizedStringKey(group.displayName))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !exercises.isEmpty {
                        Button { showingAddExercise = true } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add exercise")
                        .accessibilityIdentifier("weekly.addExercise")

                        Button { showingRemoveExercise = true } label: {
                            Image(systemName: "minus")
                        }
                        .accessibilityLabel("Remove exercise")
                        .accessibilityIdentifier("weekly.removeExercise")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                WeeklyExercisePickerView(
                    store: store,
                    title: "Add exercise",
                    group: group,
                    exercises: { exercisePickerOptions },
                    allowsCustomCreation: true
                ) { exercise in
                    do {
                        try store.addExerciseToWeeklyRoutine(
                            group: group,
                            weekContaining: weekStart,
                            exerciseID: exercise.id
                        )
                    } catch {
                        startError = "Unable to add this exercise to the weekly routine."
                    }
                }
            }
            .sheet(isPresented: $showingRemoveExercise) {
                WeeklyExercisePickerView(
                    store: store,
                    title: "Remove exercise",
                    group: group,
                    exercises: { exercises },
                    allowsCustomCreation: false
                ) { exercise in
                    do {
                        try store.removeExerciseFromWeeklyRoutine(
                            group: group,
                            weekContaining: weekStart,
                            exerciseID: exercise.id
                        )
                    } catch {
                        startError = "Unable to remove this exercise from the weekly routine."
                    }
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
        .presentationDetents([.medium, .large])
        .alert("Could not update the weekly routine", isPresented: Binding(
            get: { startError != nil },
            set: { if !$0 { startError = nil } }
        )) {
            Button("Done", role: .cancel) { startError = nil }
        } message: {
            localizedError(startError ?? "Check the routine and try again.")
        }
    }

    private func startWorkout() {
        do {
            let session = try store.startWorkout(exerciseIDs: exercises.map(\.id))
            openWorkout(session, showsMotivation: true)
        } catch {
            startError = "Check the weekly routine and try again."
        }
    }

    private func openWorkout(_ session: WorkoutSession, showsMotivation: Bool) {
        dismiss()
        onOpenWorkout(session.id, showsMotivation)
    }

    private func routineName(for session: WorkoutSession) -> Text {
        localizedRoutineName(session.routineID, routines: store.data.routines)
    }
}

private struct WeeklyExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    let title: LocalizedStringKey
    let group: TrainingMuscleGroup
    let exercises: () -> [ExerciseDefinition]
    let allowsCustomCreation: Bool
    let onSelect: (ExerciseDefinition) -> Void
    @State private var showingNewExercise = false
    @State private var searchText = ""
    @State private var selectedEquipment: String?

    private var equipmentOptions: [String] {
        Array(Set(exercises().compactMap(\.equipment)))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private var filteredExercises: [ExerciseDefinition] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let availableExercises = exercises().filter { exercise in
            selectedEquipment == nil || exercise.equipment == selectedEquipment
        }
        guard !query.isEmpty else { return availableExercises }
        return availableExercises.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                if allowsCustomCreation {
                    Section {
                        Text("Tap exercises to add them.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("weekly.exercisePicker.addGuidance")

                        HStack(spacing: 10) {
                            Label {
                                Text(LocalizedStringKey(group.displayName))
                            } icon: {
                                Image(systemName: "figure.strengthtraining.traditional")
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.focusedSurface, in: Capsule())
                            .accessibilityIdentifier("weekly.exercisePicker.muscleFilter")

                            Menu {
                                Button {
                                    selectedEquipment = nil
                                } label: {
                                    Label("All equipment", systemImage: selectedEquipment == nil ? "checkmark" : "circle")
                                }
                                .accessibilityIdentifier("weekly.exercisePicker.equipment.all")

                                ForEach(equipmentOptions, id: \.self) { equipment in
                                    Button {
                                        selectedEquipment = equipment
                                    } label: {
                                        Label {
                                            Text(LocalizedStringKey(equipment))
                                        } icon: {
                                            Image(systemName: selectedEquipment == equipment ? "checkmark" : "circle")
                                        }
                                    }
                                    .accessibilityIdentifier("weekly.exercisePicker.equipment.\(equipment)")
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "line.3.horizontal.decrease.circle")
                                    if let selectedEquipment {
                                        Text(LocalizedStringKey(selectedEquipment))
                                    } else {
                                        Text("Equipment")
                                    }
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color.focusedAccent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.focusedSurface, in: Capsule())
                            }
                            .accessibilityLabel("Filter exercises by equipment")
                            .accessibilityIdentifier("weekly.exercisePicker.equipmentFilter")
                            .disabled(equipmentOptions.isEmpty)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .listRowSeparator(.hidden)

                        Button {
                            showingNewExercise = true
                        } label: {
                            Label("Add custom exercise", systemImage: "plus.circle")
                        }
                        .accessibilityIdentifier("weekly.exercisePicker.addCustom")
                    }
                }

                if filteredExercises.isEmpty {
                    Text(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                         ? "No exercises available."
                         : "No matching exercises.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredExercises) { exercise in
                        exerciseRow(for: exercise)
                    }
                }

            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
            .accessibilityIdentifier("weeklyExercisePicker")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("weekly.exercisePicker.cancel")
                }
            }
            .sheet(isPresented: $showingNewExercise) {
                NewExerciseView(
                    store: store,
                    initialMuscleGroup: group.rawValue.capitalized
                ) { exercise in
                    onSelect(exercise)
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
        .presentationDetents([.medium, .large])
    }

    private func exerciseRow(for exercise: ExerciseDefinition) -> some View {
        Button {
            onSelect(exercise)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.title3)
                    .foregroundStyle(Color.focusedAccent)
                    .frame(width: 48, height: 48)
                    .background(
                        Color.focusedSurface,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    localizedExerciseName(exercise)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if let equipment = exercise.equipment {
                        Text(LocalizedStringKey(equipment))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: allowsCustomCreation ? "plus.circle.fill" : "minus.circle.fill")
                    .foregroundStyle(Color.focusedAccent)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("exercise.\(exercise.name)")
    }

}
