import SwiftUI
import UIKit

struct WorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var showingDatePicker = false
    @State private var showingStartMotivation: Bool
    @State private var showingCompletion = false
    @State private var pendingWorkoutAction: WorkoutDestructiveAction?
    @State private var startPhrase: String
    @State private var completionPhrase = ""
    @State private var completionSummary = WorkoutSessionSummary.empty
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
                .scrollDismissesKeyboard(.interactively)
            } else {
                ContentUnavailableView("Workout not found", systemImage: "figure.strengthtraining.traditional")
            }
        }
        .background(Color(uiColor: .systemBackground))
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil,
                        from: nil,
                        for: nil
                    )
                }
                .accessibilityIdentifier("workout.dismissKeyboard")
            }
        }
        .toolbar(showingStartMotivation ? .hidden : .visible, for: .navigationBar)
        .alert("Could not save workout", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Done", role: .cancel) { errorMessage = nil }
        } message: {
            localizedError(errorMessage ?? "The requested workout change could not be saved.")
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
            WorkoutCompletionView(phrase: completionPhrase, summary: completionSummary) {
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

    private func requestSetRemoval(sessionID: UUID, exerciseID: UUID, set: LoggedSet) {
        let request = PendingSetRemoval(
            sessionID: sessionID,
            exerciseID: exerciseID,
            setNumber: set.setNumber
        )
        if set.completed || set.weight != nil || set.repetitions != nil {
            pendingWorkoutAction = .removeSet(request)
        } else {
            removeWorkout(.removeSet(request))
        }
    }

    private func removeWorkout(_ action: WorkoutDestructiveAction) {
        do {
            switch action {
            case .delete:
                try store.deleteWorkout(sessionID: sessionID)
                dismiss()
            case .discard:
                try store.discardWorkout(sessionID: sessionID)
                dismiss()
            case .removeSet(let request):
                try withAnimation(FocusedMotion.layout(reduceMotion: reduceMotion)) {
                    try store.removeSet(
                        sessionID: request.sessionID,
                        exerciseID: request.exerciseID,
                        setNumber: request.setNumber
                    )
                }
            }
        } catch {
            errorMessage = workoutErrorMessage(error)
        }
    }

    private func finishWorkout() {
        do {
            try store.finishWorkout(sessionID: sessionID)
            guard let savedSession = store.data.workoutSessions.first(where: { $0.id == sessionID }) else {
                throw WorkoutStoreError.sessionNotFound
            }
            completionSummary = ProgressCalculator.workoutSessionSummary(for: savedSession)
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
                            .frame(width: 64, alignment: .trailing)
                        Color.clear
                            .frame(width: 44)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.focusedSecondaryText)

                    if let maximumLoad = store.maximumRecordedLoad(for: exerciseLog.exerciseID) {
                        HStack {
                            Text("Max load")
                            Spacer()
                            Text("\(AppNumberFormatting.decimalWeight(maximumLoad)) kg")
                                .monospacedDigit()
                        }
                        .font(.caption)
                        .foregroundStyle(.focusedSecondaryText)
                        .accessibilityIdentifier("workout.maxLoad")
                    }

                    ForEach(exerciseLog.sets) { set in
                        SetInputRow(
                            store: store,
                            sessionID: session.id,
                            exerciseID: exerciseLog.exerciseID,
                            set: set,
                            previousSet: previousSets?.first(where: { $0.setNumber == set.setNumber }),
                            onError: { errorMessage = workoutErrorMessage($0) }
                        )
                        .transition(FocusedMotion.verticalRow(reduceMotion: reduceMotion))
                    }

                    HStack(spacing: 16) {
                        Button {
                            do {
                                try withAnimation(FocusedMotion.layout(reduceMotion: reduceMotion)) {
                                    try store.addSet(sessionID: session.id, exerciseID: exerciseLog.exerciseID)
                                }
                            } catch {
                                errorMessage = workoutErrorMessage(error)
                            }
                        } label: {
                            Label("Add set", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .frame(minHeight: 44)
                        .foregroundStyle(.focusedAccent)
                        .accessibilityIdentifier("workout.addSet")

                        if exerciseLog.sets.count > 1,
                           let lastSet = exerciseLog.sets.max(by: { $0.setNumber < $1.setNumber }) {
                            Button {
                                requestSetRemoval(
                                    sessionID: session.id,
                                    exerciseID: exerciseLog.exerciseID,
                                    set: lastSet
                                )
                            } label: {
                                Label {
                                    Text("Remove set")
                                        .font(.subheadline.weight(.medium))
                                } icon: {
                                    Image(systemName: "minus.circle")
                                }
                                .contentShape(Rectangle())
                            }
                            .frame(minHeight: 44)
                            .buttonStyle(.plain)
                            .foregroundStyle(.focusedSecondaryText)
                            .accessibilityValue(Text(lastSet.setNumber, format: .number))
                            .accessibilityIdentifier("workout.removeSet")
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private func routineName(for session: WorkoutSession) -> Text {
        localizedRoutineName(session.routineID, routines: store.data.routines)
    }
}

private struct PendingSetRemoval {
    let sessionID: UUID
    let exerciseID: UUID
    let setNumber: Int
}

private enum WorkoutDestructiveAction {
    case delete
    case discard
    case removeSet(PendingSetRemoval)

    var dialogTitle: LocalizedStringKey {
        switch self {
        case .delete: "Delete this workout?"
        case .discard: "Discard this workout?"
        case .removeSet: "Remove this set?"
        }
    }

    var triggerTitle: LocalizedStringKey {
        switch self {
        case .delete: "Delete workout"
        case .discard: "Discard workout"
        case .removeSet: "Remove set"
        }
    }

    var confirmationTitle: LocalizedStringKey { triggerTitle }

    var message: LocalizedStringKey {
        switch self {
        case .delete: "Only this completed workout and its logged sets will be removed."
        case .discard: "Only this in-progress workout and its logged sets will be removed."
        case .removeSet: "The last set of this exercise and its recorded values will be removed."
        }
    }

    var triggerIdentifier: String {
        switch self {
        case .delete: "workout.deleteWorkout"
        case .discard: "workout.discardWorkout"
        case .removeSet: "workout.removeSet"
        }
    }

    var confirmationIdentifier: String {
        switch self {
        case .delete: "workout.confirmDelete"
        case .discard: "workout.confirmDiscard"
        case .removeSet: "workout.confirmRemoveSet"
        }
    }
}

private func workoutErrorMessage(_ error: Error) -> String {
    (error as? WorkoutStoreError)?.userMessage ?? "The requested workout change could not be saved."
}

private enum SetInputField: Hashable {
    case weight
    case repetitions
}

private struct SetInputRow: View {
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    let exerciseID: UUID
    let set: LoggedSet
    let previousSet: LoggedSet?
    let onError: (Error) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focusedField: SetInputField?
    @State private var editedWeightText: String?
    @State private var repetitionsText: String
    @State private var showingCompletionFeedback = false
    @State private var feedbackToken = 0
    @State private var feedbackResetTask: Task<Void, Never>?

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
                    .focused($focusedField, equals: .weight)
                    .onSubmit { save(completed: set.completed) }
                    .onChange(of: editedWeightText) { _, _ in save(completed: false) }
                Text("×")
                    .foregroundStyle(.focusedSecondaryText)
                TextField("reps", text: $repetitionsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 58)
                    .focused($focusedField, equals: .repetitions)
                    .onSubmit { save(completed: set.completed) }
                    .onChange(of: repetitionsText) { _, _ in save(completed: false) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(previousText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.focusedSecondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 64, alignment: .trailing)

            Button {
                toggleCompletion()
            } label: {
                ZStack {
                    if showingCompletionFeedback {
                        SetCompletionBurst()
                            .id(feedbackToken)
                    }
                    Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(set.completed ? Color.focusedAccent : .secondary)
                        .scaleEffect(showingCompletionFeedback ? 1.12 : 1)
                        .animation(
                            reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.5),
                            value: showingCompletionFeedback
                        )
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(set.completed ? "Completed set" : "Complete set")
            .accessibilityIdentifier("set.complete.\(set.setNumber)")
        }
        .frame(minHeight: 44)
        .onChange(of: focusedField) { previous, current in
            guard previous != nil, current == nil else { return }
            completeIfValid()
        }
        .onChange(of: set.completed) { _, isCompleted in
            if !isCompleted {
                cancelCompletionFeedback()
            }
        }
        .onDisappear {
            feedbackResetTask?.cancel()
        }
    }

    private var weightText: String {
        editedWeightText ?? set.weight.map { AppNumberFormatting.decimalWeight($0) } ?? ""
    }

    private var weightTextBinding: Binding<String> {
        Binding(
            get: { weightText },
            set: { editedWeightText = AppNumberFormatting.normalizeDecimalInput($0) }
        )
    }

    private var previousText: String {
        guard let previousSet,
              let weight = previousSet.weight,
              let repetitions = previousSet.repetitions else { return "—" }
        let kilograms = store.convertedWeight(weight, from: previousSet.unit, to: .kilograms)
        return "\(AppNumberFormatting.decimalWeight(kilograms)) × \(repetitions)"
    }

    @discardableResult
    private func save(completed: Bool) -> Bool {
        let weight = Double(AppNumberFormatting.normalizeDecimalInput(weightText))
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
            return true
        } catch {
            onError(error)
            return false
        }
    }

    private var parsedWeight: Double? {
        guard let value = Double(AppNumberFormatting.normalizeDecimalInput(weightText)),
              value.isFinite, value >= 0 else { return nil }
        return value
    }

    private var parsedRepetitions: Int? {
        guard let value = Int(repetitionsText), value >= 0 else { return nil }
        return value
    }

    private var isCurrentlyCompleted: Bool {
        store.data.workoutSessions
            .first(where: { $0.id == sessionID })?
            .exercises.first(where: { $0.exerciseID == exerciseID })?
            .sets.first(where: { $0.setNumber == set.setNumber })?
            .completed ?? set.completed
    }

    private func completeIfValid() {
        guard !isCurrentlyCompleted else { return }
        guard parsedWeight != nil, parsedRepetitions != nil else { return }
        guard save(completed: true) else { return }
        playCompletionFeedback()
    }

    private func toggleCompletion() {
        if set.completed {
            _ = save(completed: false)
            cancelCompletionFeedback()
        } else if parsedWeight == nil || parsedRepetitions == nil {
            onError(WorkoutStoreError.incompleteSet)
        } else {
            completeIfValid()
        }
    }

    private func playCompletionFeedback() {
        feedbackResetTask?.cancel()
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.7)
        guard !reduceMotion else { return }

        feedbackToken += 1
        showingCompletionFeedback = true
        feedbackResetTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(520))
            guard !Task.isCancelled else { return }
            showingCompletionFeedback = false
        }
    }

    private func cancelCompletionFeedback() {
        feedbackResetTask?.cancel()
        feedbackResetTask = nil
        showingCompletionFeedback = false
    }

}

private struct SetCompletionBurst: View {
    @State private var expanded = false

    var body: some View {
        Circle()
            .stroke(Color.focusedAccent, lineWidth: 2)
            .frame(width: 20, height: 20)
            .scaleEffect(expanded ? 1.9 : 0.6)
            .opacity(expanded ? 0 : 0.9)
            .onAppear {
                withAnimation(.easeOut(duration: 0.45)) {
                    expanded = true
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
