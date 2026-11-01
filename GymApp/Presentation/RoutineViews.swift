import SwiftUI

struct RoutineListView: View {
    @ObservedObject var store: WorkoutStore
    @State private var showingEditor = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.data.routines) { routine in
                    NavigationLink {
                        RoutineDetailView(store: store, routine: routine)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(routine.name)
                                .font(.headline)
                            HStack(spacing: 4) {
                                Text(routine.exercises.count, format: .number)
                                Text(routine.exercises.count == 1 ? "Exercise" : "Exercises")
                            }
                            .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Routines")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingEditor = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create routine")
                }
            }
            .sheet(isPresented: $showingEditor) {
                RoutineEditorView(store: store)
            }
        }
        .fadingScrollEdgeNavigationBar()
    }
}

struct RoutineDetailView: View {
    @ObservedObject var store: WorkoutStore
    let routine: Routine
    @State private var sessionID: UUID?
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                Button {
                    do {
                        sessionID = try store.startWorkout(routineID: routine.id).id
                    } catch let error as WorkoutStoreError {
                        errorMessage = error.userMessage
                    } catch {
                        errorMessage = "The requested workout change could not be saved."
                    }
                } label: {
                    Label("Start workout", systemImage: "play.fill")
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.focusedAccent)
            }

            Section("Exercises") {
                ForEach(routine.exercises.sorted { $0.order < $1.order }) { routineExercise in
                    if let exercise = store.data.exercises.first(where: { $0.id == routineExercise.exerciseID }) {
                        HStack {
                            localizedExerciseName(exercise)
                            Spacer()
                            Text("\(routineExercise.targetSets) × \(routineExercise.targetRepetitions.map(String.init) ?? "—")")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemBackground))
        .navigationTitle(routine.name)
        .alert("Could not start workout", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Done", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "The requested workout change could not be saved.")
        }
        .navigationDestination(item: $sessionID) { id in
            WorkoutView(store: store, sessionID: id)
        }
    }
}

struct RoutineEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    @State private var name = ""
    @State private var selectedExerciseIDs: Set<UUID> = []
    @State private var showingNewExercise = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Routine") {
                    TextField("Routine name", text: $name)
                }

                Section {
                    ForEach(store.data.exercises) { exercise in
                        Button {
                            toggle(exercise.id)
                        } label: {
                            HStack {
                                localizedExerciseName(exercise)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: selectedExerciseIDs.contains(exercise.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedExerciseIDs.contains(exercise.id) ? Color.focusedAccent : .secondary)
                            }
                        }
                    }
                    Button {
                        showingNewExercise = true
                    } label: {
                        Label("Add custom exercise", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Exercises")
                } footer: {
                    Text("The order here becomes the order of the workout.")
                }

                if let errorMessage {
                    Section { localizedError(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle("New routine")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedExerciseIDs.isEmpty)
                }
            }
            .sheet(isPresented: $showingNewExercise) {
                NewExerciseView(store: store) { exercise in
                    selectedExerciseIDs.insert(exercise.id)
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func toggle(_ id: UUID) {
        if selectedExerciseIDs.contains(id) {
            selectedExerciseIDs.remove(id)
        } else {
            selectedExerciseIDs.insert(id)
        }
    }

    private func save() {
        do {
            _ = try store.createRoutine(name: name, exerciseIDs: orderedSelection)
            dismiss()
        } catch let error as WorkoutStoreError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Unable to create the routine."
        }
    }

    private var orderedSelection: [UUID] {
        store.data.exercises.compactMap { selectedExerciseIDs.contains($0.id) ? $0.id : nil }
    }
}

struct NewExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    let onCreate: (ExerciseDefinition) -> Void
    @State private var name = ""
    @State private var muscleGroup: String
    @State private var equipment = ""
    @State private var errorMessage: String?

    init(
        store: WorkoutStore,
        initialMuscleGroup: String? = nil,
        onCreate: @escaping (ExerciseDefinition) -> Void
    ) {
        self.store = store
        self.onCreate = onCreate
        _muscleGroup = State(initialValue: initialMuscleGroup ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Exercise name", text: $name)
                    .accessibilityIdentifier("customExercise.name")
                TextField("Muscle group (optional)", text: $muscleGroup)
                    .accessibilityIdentifier("customExercise.muscleGroup")
                TextField("Equipment (optional)", text: $equipment)
                    .accessibilityIdentifier("customExercise.equipment")
                if let errorMessage {
                    localizedError(errorMessage).foregroundStyle(.red)
                }
            }
            .navigationTitle("Custom exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { add() }
                        .accessibilityIdentifier("customExercise.add")
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func add() {
        do {
            let exercise = try store.createExercise(
                name: name,
                muscleGroup: muscleGroup.isEmpty ? nil : muscleGroup,
                equipment: equipment.isEmpty ? nil : equipment
            )
            onCreate(exercise)
            dismiss()
        } catch let error as WorkoutStoreError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Unable to add this exercise."
        }
    }
}

private extension WorkoutStoreError {
    var localizedDescription: String {
        switch self {
        case .invalidExerciseName: return "Enter an exercise name."
        case .duplicateExercise: return "An exercise with this name already exists."
        case .invalidRoutineName: return "Enter a routine name."
        case .invalidRoutine: return "Choose at least one valid exercise."
        default: return "The requested change could not be saved."
        }
    }
}
