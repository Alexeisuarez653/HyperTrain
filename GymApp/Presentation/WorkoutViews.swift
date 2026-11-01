import SwiftUI
import UIKit

struct WorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    @Environment(\.locale) private var locale
    @State private var showingDatePicker = false
    @State private var showingStartMotivation: Bool
    @State private var showingCompletion = false
    @State private var pendingWorkoutAction: WorkoutDestructiveAction?
    @State private var startPhrase: String
    @State private var completionPhrase = ""
    @State private var errorMessage: String?

    init(store: WorkoutStore, sessionID: UUID, showsStartMotivation: Bool = false) {
        self.store = store
        self.sessionID = sessionID
        _showingStartMotivation = State(initialValue: showsStartMotivation)
        _startPhrase = State(initialValue: showsStartMotivation
            ? MotivationPhraseCatalog.randomText(
                for: .start,
                language: SharedAppSettings.currentLanguage
            )
            : "")
    }

    private var session: WorkoutSession? {
        store.data.workoutSessions.first(where: { $0.id == sessionID })
    }

    var body: some View {
        Group {
            if showingStartMotivation {
                WorkoutMotivationView(phrase: startPhrase) {
                    showingStartMotivation = false
                }
                .ignoresSafeArea()
            } else if let session {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header(for: session)
                        ForEach(session.exercises) { exerciseLog in
                            exerciseSection(exerciseLog, session: session)
                        }
                        if session.completedAt == nil {
                            Button("Finish workout") {
                                finishWorkout()
                            }
                            .buttonStyle(AccentButtonStyle())
                            .accessibilityIdentifier("workout.finishWorkout")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                        }

                        destructiveWorkoutButton(for: session)
                    }
                    .padding(20)
                }
            } else {
                ContentUnavailableView("Workout not found", systemImage: "figure.strengthtraining.traditional")
            }
        }
        .background(Color(uiColor: .systemBackground))
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(showingStartMotivation ? .hidden : .visible, for: .navigationBar)
        .alert("Could not save workout", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Done", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "The requested workout change could not be saved.")
        }
        .confirmationDialog(
            pendingWorkoutAction?.dialogTitle ?? "Workout action",
            isPresented: Binding(
                get: { pendingWorkoutAction != nil },
                set: { if !$0 { pendingWorkoutAction = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let action = pendingWorkoutAction {
                Button(action.confirmationTitle, role: .destructive) {
                    removeWorkout(action)
                }
                .accessibilityIdentifier(action.confirmationIdentifier)
            }
            Button("Cancel", role: .cancel) {
                pendingWorkoutAction = nil
            }
            .accessibilityIdentifier("workout.cancelDestructiveAction")
        } message: {
            Text(pendingWorkoutAction?.message ?? "")
        }
        .fullScreenCover(isPresented: $showingCompletion) {
            WorkoutCompletionView(phrase: completionPhrase) {
                showingCompletion = false
                dismiss()
            }
        }
    }

    @ViewBuilder
    private func destructiveWorkoutButton(for session: WorkoutSession) -> some View {
        let action: WorkoutDestructiveAction = session.completedAt == nil ? .discard : .delete
        Button(action.triggerTitle, role: .destructive) {
            pendingWorkoutAction = action
        }
        .accessibilityIdentifier(action.triggerIdentifier)
        .frame(maxWidth: .infinity)
        .padding(.top, session.completedAt == nil ? 0 : 8)
    }

    private func removeWorkout(_ action: WorkoutDestructiveAction) {
        do {
            switch action {
            case .delete:
                try store.deleteWorkout(sessionID: sessionID)
            case .discard:
                try store.discardWorkout(sessionID: sessionID)
            }
            dismiss()
        } catch {
            errorMessage = workoutErrorMessage(error)
        }
    }

    private func finishWorkout() {
        do {
            try store.finishWorkout(sessionID: sessionID)
            completionPhrase = MotivationPhraseCatalog.randomText(
                for: .completion,
                language: SharedAppSettings.currentLanguage
            )
            showingCompletion = true
        } catch {
            errorMessage = workoutErrorMessage(error)
        }
    }

    @ViewBuilder
    private func header(for session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            routineName(for: session)
                .font(.largeTitle.bold())
            HStack {
                Label {
                    Text(session.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                } icon: {
                    Image(systemName: "calendar")
                }
                .foregroundStyle(.focusedSecondaryText)
                Spacer()
                Button("Change date") { showingDatePicker = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.focusedAccent)
            }
        }
        .sheet(isPresented: $showingDatePicker) {
            NavigationStack {
                DatePicker(
                    "Workout date",
                    selection: Binding(
                        get: { session.date },
                        set: {
                            do {
                                try store.updateSessionDate(sessionID: session.id, date: $0)
                            } catch {
                                errorMessage = workoutErrorMessage(error)
                            }
                        }
                    ),
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .padding()
                .navigationTitle("Workout date")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showingDatePicker = false }
                    }
                }
            }
            .fadingScrollEdgeNavigationBar()
            .presentationDetents([.medium])
        }
    }

    @ViewBuilder
    private func exerciseSection(_ exerciseLog: WorkoutExerciseLog, session: WorkoutSession) -> some View {
        let exercise = store.data.exercises.first(where: { $0.id == exerciseLog.exerciseID })
        let previousSets = store.previousSets(for: exerciseLog.exerciseID, before: session)

        FocusedSection(title: exercise.map(localizedExerciseName) ?? Text("Exercise")) {
            FocusedCard {
                VStack(spacing: 10) {
                    HStack {
                        Text("Set")
                            .frame(width: 34, alignment: .leading)
                        Text("Current")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Previous")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.focusedSecondaryText)
                            .frame(width: 96, alignment: .trailing)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.focusedSecondaryText)

                    ForEach(exerciseLog.sets) { set in
                        SetInputRow(
                            store: store,
                            sessionID: session.id,
                            exerciseID: exerciseLog.exerciseID,
                            set: set,
                            previousSet: previousSets?.first(where: { $0.setNumber == set.setNumber }),
                            onError: { errorMessage = workoutErrorMessage($0) }
                        )
                    }

                    Button {
                        do {
                            try store.addSet(sessionID: session.id, exerciseID: exerciseLog.exerciseID)
                        } catch {
                            errorMessage = workoutErrorMessage(error)
                        }
                    } label: {
                        Label("Add set", systemImage: "plus.circle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .foregroundStyle(.focusedAccent)
                    .padding(.top, 4)
                }
            }
        }
    }

    private func routineName(for session: WorkoutSession) -> Text {
        localizedRoutineName(session.routineID, routines: store.data.routines)
    }
}

private enum WorkoutDestructiveAction {
    case delete
    case discard

    var dialogTitle: String {
        switch self {
        case .delete: "Delete this workout?"
        case .discard: "Discard this workout?"
        }
    }

    var triggerTitle: String {
        switch self {
        case .delete: "Delete workout"
        case .discard: "Discard workout"
        }
    }

    var confirmationTitle: String { triggerTitle }

    var message: String {
        switch self {
        case .delete: "Only this completed workout and its logged sets will be removed."
        case .discard: "Only this in-progress workout and its logged sets will be removed."
        }
    }

    var triggerIdentifier: String {
        switch self {
        case .delete: "workout.deleteWorkout"
        case .discard: "workout.discardWorkout"
        }
    }

    var confirmationIdentifier: String {
        switch self {
        case .delete: "workout.confirmDelete"
        case .discard: "workout.confirmDiscard"
        }
    }
}

private func workoutErrorMessage(_ error: Error) -> String {
    (error as? WorkoutStoreError)?.userMessage ?? "The requested workout change could not be saved."
}

private struct SetInputRow: View {
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    let exerciseID: UUID
    let set: LoggedSet
    let previousSet: LoggedSet?
    let onError: (Error) -> Void
    @Environment(\.locale) private var locale
    @State private var editedWeightText: String?
    @State private var repetitionsText: String

    init(
        store: WorkoutStore,
        sessionID: UUID,
        exerciseID: UUID,
        set: LoggedSet,
        previousSet: LoggedSet?,
        onError: @escaping (Error) -> Void
    ) {
        self.store = store
        self.sessionID = sessionID
        self.exerciseID = exerciseID
        self.set = set
        self.previousSet = previousSet
        self.onError = onError
        _repetitionsText = State(initialValue: set.repetitions.map(String.init) ?? "")
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(set.setNumber, format: .number)
                .font(.subheadline.weight(.semibold))
                .frame(width: 34, alignment: .leading)

            HStack(spacing: 6) {
                TextField("kg", text: weightTextBinding)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 70)
                    .onSubmit { save(completed: set.completed) }
                    .onChange(of: editedWeightText) { _, _ in save(completed: false) }
                Text("×")
                    .foregroundStyle(.focusedSecondaryText)
                TextField("reps", text: $repetitionsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 58)
                    .onSubmit { save(completed: set.completed) }
                    .onChange(of: repetitionsText) { _, _ in save(completed: false) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(previousText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.focusedSecondaryText)
                .frame(width: 78, alignment: .trailing)

            Button {
                save(completed: !set.completed)
            } label: {
                Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(set.completed ? Color.focusedAccent : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(set.completed ? "Completed set" : "Complete set")
            .accessibilityIdentifier("set.complete.\(set.setNumber)")
        }
        .frame(minHeight: 44)
    }

    private var weightText: String {
        editedWeightText ?? set.weight.map { Self.format($0, locale: locale) } ?? ""
    }

    private var weightTextBinding: Binding<String> {
        Binding(
            get: { weightText },
            set: { editedWeightText = $0 }
        )
    }

    private var previousText: String {
        guard let previousSet,
              let weight = previousSet.weight,
              let repetitions = previousSet.repetitions else { return "—" }
        return "\(Self.format(weight, locale: locale)) × \(repetitions)"
    }

    private func save(completed: Bool) {
        let weight = Double(weightText.replacingOccurrences(of: ",", with: "."))
        let repetitions = Int(repetitionsText)
        do {
            try store.updateSet(
                sessionID: sessionID,
                exerciseID: exerciseID,
                setNumber: set.setNumber,
                weight: weight,
                repetitions: repetitions,
                completed: completed
            )
        } catch {
            onError(error)
        }
    }

    private static func format(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).locale(locale))
    }
}
