import SwiftUI

struct CalendarHistoryView: View {
    @ObservedObject var store: WorkoutStore
    @State private var selectedDate = Date.now

    private var monthRange: (Date, Date) {
        let calendar = Calendar.current
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: selectedDate)) ?? selectedDate
        let end = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: start) ?? selectedDate
        return (start, end)
    }

    private var summaries: [CalendarDaySummary] {
        store.calendarSummary(from: monthRange.0, through: monthRange.1)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("Month", selection: $selectedDate, displayedComponents: [.date])
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .tint(.focusedAccent)
                }

                Section("Activity") {
                    let activeDays = summaries.filter(\.hasActivity)
                    if activeDays.isEmpty {
                        ContentUnavailableView("No activity yet", systemImage: "calendar.badge.plus", description: Text("Completed workouts and body-weight entries will appear here."))
                            .listRowBackground(Color.clear)
                    } else {
                        ForEach(activeDays) { summary in
                            CalendarDayRow(store: store, summary: summary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Calendar")
        }
    }
}

private struct CalendarDayRow: View {
    @ObservedObject var store: WorkoutStore
    let summary: CalendarDaySummary

    var sessions: [WorkoutSession] {
        store.data.workoutSessions.filter {
            Calendar.current.isDate($0.date, inSameDayAs: summary.date)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(summary.date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.headline)
                Spacer()
                if summary.bodyWeightCount > 0 {
                    Label("Weight", systemImage: "scalemass")
                        .font(.caption)
                        .foregroundStyle(.focusedSecondaryText)
                }
            }

            ForEach(sessions) { session in
                NavigationLink {
                    WorkoutView(store: store, sessionID: session.id)
                } label: {
                    HStack {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .foregroundStyle(.focusedAccent)
                        Text(routineName(for: session))
                        Spacer()
                        Text("\(session.exercises.count) exercises")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func routineName(for session: WorkoutSession) -> String {
        guard let routineID = session.routineID,
              let routine = store.data.routines.first(where: { $0.id == routineID }) else {
            return "Free workout"
        }
        return routine.name
    }
}
