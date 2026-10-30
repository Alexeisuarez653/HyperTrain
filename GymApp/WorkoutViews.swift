import SwiftUI

struct WorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    @State private var showingDatePicker = false
    @State private var showingFinishConfirmation = false

    private var session: WorkoutSession? {
        store.data.workoutSessions.first(where: { $0.id == sessionID })
    }

    var body: some View {
        Group {
            if let session {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header(for: session)
                        ForEach(session.exercises) { exerciseLog in
                            exerciseSection(exerciseLog, session: session)
                        }
                        Button("Finish workout") {
                            showingFinishConfirmation = true
                        }
                        .buttonStyle(AccentButtonStyle())
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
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
        .confirmationDialog("Finish this workout?", isPresented: $showingFinishConfirmation) {
            Button("Finish") {
                try? store.finishWorkout(sessionID: sessionID)
                dismiss()
            }
            Button("Keep training", role: .cancel) { }
        }
    }

    @ViewBuilder
    private func header(for session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(routineName(for: session))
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
                        set: { try? store.updateSessionDate(sessionID: session.id, date: $0) }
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
            .presentationDetents([.medium])
        }
    }

    @ViewBuilder
    private func exerciseSection(_ exerciseLog: WorkoutExerciseLog, session: WorkoutSession) -> some View {
        let exerciseName = store.data.exercises.first(where: { $0.id == exerciseLog.exerciseID })?.name ?? "Exercise"
        let previous = store.previousSession(for: exerciseLog.exerciseID, routineID: session.routineID, before: session.date)
        let previousLog = previous?.exercises.first(where: { $0.exerciseID == exerciseLog.exerciseID })

        FocusedSection(title: exerciseName) {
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
                            previousSet: previousLog?.sets.first(where: { $0.setNumber == set.setNumber })
                        )
                    }
                }
            }
        }
    }

    private func routineName(for session: WorkoutSession) -> String {
        guard let routineID = session.routineID,
              let routine = store.data.routines.first(where: { $0.id == routineID }) else {
            return "Free workout"
        }
        return routine.name
    }
}

private struct SetInputRow: View {
    @ObservedObject var store: WorkoutStore
    let sessionID: UUID
    let exerciseID: UUID
    let set: LoggedSet
    let previousSet: LoggedSet?
    @State private var weightText: String
    @State private var repetitionsText: String

    init(store: WorkoutStore, sessionID: UUID, exerciseID: UUID, set: LoggedSet, previousSet: LoggedSet?) {
        self.store = store
        self.sessionID = sessionID
        self.exerciseID = exerciseID
        self.set = set
        self.previousSet = previousSet
        _weightText = State(initialValue: set.weight.map(Self.format) ?? "")
        _repetitionsText = State(initialValue: set.repetitions.map(String.init) ?? "")
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("\(set.setNumber)")
                .font(.subheadline.weight(.semibold))
                .frame(width: 34, alignment: .leading)

            HStack(spacing: 6) {
                TextField("kg", text: $weightText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 70)
                    .onSubmit { save(completed: set.completed) }
                Text("×")
                    .foregroundStyle(.focusedSecondaryText)
                TextField("reps", text: $repetitionsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 58)
                    .onSubmit { save(completed: set.completed) }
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
        }
        .frame(minHeight: 44)
    }

    private var previousText: String {
        guard let previousSet,
              let weight = previousSet.weight,
              let repetitions = previousSet.repetitions else { return "—" }
        return "\(Self.format(weight)) × \(repetitions)"
    }

    private func save(completed: Bool) {
        let weight = Double(weightText.replacingOccurrences(of: ",", with: "."))
        let repetitions = Int(repetitionsText)
        try? store.updateSet(
            sessionID: sessionID,
            exerciseID: exerciseID,
            setNumber: set.setNumber,
            weight: weight,
            repetitions: repetitions,
            completed: completed
        )
    }

    private static func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }
}
