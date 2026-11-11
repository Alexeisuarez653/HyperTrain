import SwiftUI

struct CalendarHistoryView: View {
    @ObservedObject var store: WorkoutStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var selectedDate = Date.now
    @State private var monthDirection: CGFloat = 1
    @State private var selectedWorkoutSessionID: UUID?

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = locale
        return calendar
    }

    private var monthRange: (Date, Date) {
        let start = calendar.dateInterval(of: .month, for: selectedDate)?.start ?? selectedDate
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: start) ?? start
        let end = calendar.date(byAdding: .day, value: -1, to: nextMonth) ?? selectedDate
        return (start, end)
    }

    private var summaries: [CalendarDaySummary] {
        store.calendarSummary(from: monthRange.0, through: monthRange.1, calendar: calendar)
    }

    private var summariesByDay: [Date: CalendarDaySummary] {
        var result: [Date: CalendarDaySummary] = [:]
        for summary in summaries {
            result[calendar.startOfDay(for: summary.date)] = summary
        }
        return result
    }

    private var monthWeeks: [[Date?]] {
        CalendarMonthGrid.weeks(containing: selectedDate, calendar: calendar)
    }

    private var weekdayHeaders: [(symbol: String, name: String)] {
        let shortSymbols = calendar.veryShortStandaloneWeekdaySymbols
        let fullSymbols = calendar.standaloneWeekdaySymbols
        guard shortSymbols.count == 7, fullSymbols.count == 7 else { return [] }

        let firstIndex = calendar.firstWeekday - 1
        return (0..<7).map { offset in
            let index = (firstIndex + offset) % 7
            return (shortSymbols[index], fullSymbols[index])
        }
    }

    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        monthHeader
                        monthGrid
                    }
                    .id(monthRange.0)
                    .transition(
                        FocusedMotion.monthChange(
                            forward: monthDirection > 0,
                            reduceMotion: reduceMotion
                        )
                    )
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                }

                Section("Activity") {
                    let activeDays = summaries.filter(\.hasActivity)
                    if activeDays.isEmpty {
                        ContentUnavailableView(
                            "No activity yet",
                            systemImage: "calendar.badge.plus",
                            description: Text("Completed workouts and body-weight entries will appear here.")
                        )
                        .accessibilityIdentifier("calendar.activity.emptyState")
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(activeDays) { summary in
                            CalendarDayRow(store: store, summary: summary) { sessionID in
                                selectedWorkoutSessionID = sessionID
                            }
                        }
                    }
                }
                .transaction { transaction in
                    transaction.animation = nil
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Calendar")
            .navigationDestination(item: $selectedWorkoutSessionID) { sessionID in
                WorkoutView(store: store, sessionID: sessionID)
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private var monthHeader: some View {
        HStack {
            Button {
                moveMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Previous month")
            .accessibilityHint("Show the previous month.")
            .accessibilityIdentifier("calendar.previousMonth")

            Spacer(minLength: 8)
            Text(selectedDate, format: .dateTime.month(.wide).year())
                .font(.headline)
                .accessibilityIdentifier("calendar.monthTitle")
            Spacer(minLength: 8)

            Button {
                moveMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Next month")
            .accessibilityHint("Show the next month.")
            .accessibilityIdentifier("calendar.nextMonth")
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.primary)
    }

    private var monthGrid: some View {
        LazyVGrid(columns: gridColumns, spacing: 4) {
            ForEach(weekdayHeaders.indices, id: \.self) { index in
                Text(weekdayHeaders[index].symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.focusedSecondaryText)
                    .frame(maxWidth: .infinity, minHeight: 24)
                    .accessibilityLabel(weekdayHeaders[index].name)
                    .accessibilityAddTraits(.isHeader)
            }

            ForEach(Array(monthWeeks.enumerated()), id: \.offset) { _, week in
                ForEach(week.indices, id: \.self) { index in
                    if let date = week[index] {
                        dayButton(for: date)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("calendar.monthGrid")
    }

    private func dayButton(for date: Date) -> some View {
        let dayStart = calendar.startOfDay(for: date)
        let summary = summariesByDay[dayStart] ?? CalendarDaySummary(
            date: dayStart,
            workoutCount: 0,
            bodyWeightCount: 0
        )
        let state = TrainingCalendarDayState.resolve(
            summary: summary,
            isToday: calendar.isDateInToday(date)
        )
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let dayNumber = calendar.component(.day, from: date)

        return Button {
            withAnimation(FocusedMotion.feedback(reduceMotion: reduceMotion)) {
                selectedDate = date
            }
        } label: {
            CalendarDayMarker(day: dayNumber, state: state, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(
            .dateTime.weekday(.wide).month(.wide).day().year().locale(locale)
        ))
        .accessibilityValue(state.accessibilityValue)
        .accessibilityHint("Select this day to view activity.")
        .accessibilityIdentifier("calendar.day.\(dayNumber).\(state.identifier)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func moveMonth(by offset: Int) {
        guard let nextDate = calendar.date(byAdding: .month, value: offset, to: selectedDate) else { return }
        monthDirection = offset > 0 ? 1 : -1
        withAnimation(FocusedMotion.layout(reduceMotion: reduceMotion)) {
            selectedDate = nextDate
        }
    }
}

private struct CalendarDayMarker: View {
    let day: Int
    let state: TrainingCalendarDayState
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(state.isTrained ? Color.focusedAccent : .clear)

            if state.isToday {
                Circle()
                    .stroke(Color.white.opacity(0.85), lineWidth: 2)
                    .padding(state.isTrained ? -3 : 0)
            } else if isSelected {
                Circle()
                    .stroke(Color.focusedSecondaryText.opacity(0.85), lineWidth: 1.5)
                    .padding(-2)
            }

            VStack(spacing: -3) {
                Text(day, format: .number)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                if state.isTrained {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .bold))
                } else {
                    Color.clear.frame(height: 9)
                }
            }
            .foregroundStyle(state.isTrained ? Color.black : Color.primary)
        }
        .frame(width: 36, height: 36)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
}

private struct CalendarDayRow: View {
    @ObservedObject var store: WorkoutStore
    let summary: CalendarDaySummary
    let onOpenWorkout: (UUID) -> Void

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
                Button {
                    onOpenWorkout(session.id)
                } label: {
                    HStack {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .foregroundStyle(.focusedAccent)
                        routineName(for: session)
                        Spacer()
                        HStack(spacing: 4) {
                            Text(session.exercises.count, format: .number)
                            Text(session.exercises.count == 1 ? "Exercise" : "Exercises")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("calendar.workout.\(session.id)")
            }
        }
        .padding(.vertical, 4)
    }

    private func routineName(for session: WorkoutSession) -> Text {
        let exerciseIDs = Set(session.exercises.map(\.exerciseID))
        let exercises = store.data.exercises.filter { exerciseIDs.contains($0.id) }
        let groups = TrainingMuscleGroup.allCases.filter { group in
            exercises.contains(where: group.matches)
        }

        if !groups.isEmpty {
            return Text(groups.map(\.displayName).joined(separator: ", "))
        }
        return localizedRoutineName(session.routineID, routines: store.data.routines)
    }
}

private extension TrainingCalendarDayState {
    var isTrained: Bool {
        self == .trained || self == .trainedToday
    }

    var isToday: Bool {
        self == .today || self == .trainedToday
    }

    var identifier: String {
        switch self {
        case .untrained: "untrained"
        case .trained: "trained"
        case .today: "today"
        case .trainedToday: "trainedToday"
        }
    }

    var accessibilityValue: String {
        switch self {
        case .untrained: String(localized: "No workout")
        case .trained: String(localized: "Workout day")
        case .today: String(localized: "Today")
        case .trainedToday: String(localized: "Workout day, today")
        }
    }
}
