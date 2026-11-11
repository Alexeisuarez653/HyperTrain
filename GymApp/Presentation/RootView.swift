import SwiftUI

struct RootView: View {
    @ObservedObject var store: WorkoutStore

    var body: some View {
        TabView {
            TrainingHomeView(store: store)
                .tabItem { Label("Train", systemImage: "figure.strengthtraining.traditional") }

            CalendarHistoryView(store: store)
                .tabItem { Label("Calendar", systemImage: "calendar") }

            ProgressListView(store: store)
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }

            MoreView(store: store)
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(.focusedAccent)
        .preferredColorScheme(.dark)
    }
}

struct TrainingHomeView: View {
    @ObservedObject var store: WorkoutStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedSessionID: UUID?
    @State private var shouldShowStartMotivation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            Image("MuscleTrainLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 42, height: 42)
                                .accessibilityHidden(true)
                            Text("MuscleTrain")
                                .font(.largeTitle.bold())
                        }
                        .accessibilityElement(children: .combine)
                        Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                            .foregroundStyle(.focusedSecondaryText)
                    }

                    WeeklyMuscleGroupSummaryView(store: store) { sessionID, showsMotivation in
                        shouldShowStartMotivation = showsMotivation
                        selectedSessionID = sessionID
                    }

                    let inProgressSessions = store.inProgressSessions
                    if !inProgressSessions.isEmpty {
                        FocusedSection(title: "Continue") {
                            VStack(spacing: 12) {
                                ForEach(inProgressSessions) { session in
                                    FocusedCard {
                                        VStack(alignment: .leading, spacing: 14) {
                                            if let muscleGroupSummary = muscleGroupSummary(for: session) {
                                                muscleGroupSummary
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(Color.focusedAccent)
                                            }
                                            routineName(for: session)
                                                .font(.title3.weight(.semibold))
                                            HStack(spacing: 4) {
                                                Text("Started")
                                                Text(session.date, format: .dateTime.month(.abbreviated).day())
                                            }
                                            .font(.subheadline)
                                            .foregroundStyle(.focusedSecondaryText)
                                            Button("Continue workout") {
                                                shouldShowStartMotivation = false
                                                selectedSessionID = session.id
                                            }
                                            .buttonStyle(AccentButtonStyle())
                                            .accessibilityIdentifier("continueWorkout")
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .transition(FocusedMotion.verticalRow(reduceMotion: reduceMotion))
                                }
                            }
                        }
                        .transition(FocusedMotion.verticalRow(reduceMotion: reduceMotion))
                    }

                }
                .padding(20)
                .animation(
                    FocusedMotion.layout(reduceMotion: reduceMotion),
                    value: store.inProgressSessions.map(\.id)
                )
            }
            .background(Color(uiColor: .systemBackground))
            .navigationDestination(item: $selectedSessionID) { sessionID in
                WorkoutView(
                    store: store,
                    sessionID: sessionID,
                    showsStartMotivation: shouldShowStartMotivation
                )
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func routineName(for session: WorkoutSession) -> Text {
        guard let routineID = session.routineID,
              let routine = store.data.routines.first(where: { $0.id == routineID }) else {
            return Text("Free workout")
        }
        return Text(verbatim: routine.name)
    }

    private func muscleGroupSummary(for session: WorkoutSession) -> Text? {
        let exerciseIDs = Set(session.exercises.map(\.exerciseID))
        let groups = TrainingMuscleGroup.allCases.filter { group in
            store.data.exercises.contains { exerciseIDs.contains($0.id) && group.matches($0) }
        }
        guard let first = groups.first else { return nil }
        return groups.dropFirst().reduce(Text(LocalizedStringKey(first.displayName))) { summary, group in
            summary + Text(verbatim: " · ") + Text(LocalizedStringKey(group.displayName))
        }
    }
}
