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

                    if let activeSessionID = store.activeSessionID,
                       let session = store.data.workoutSessions.first(where: { $0.id == activeSessionID }) {
                        FocusedSection(title: "Continue") {
                            FocusedCard {
                                VStack(alignment: .leading, spacing: 14) {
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
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                }
                .padding(20)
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
}
