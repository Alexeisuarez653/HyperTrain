import SwiftUI

struct RootView: View {
    @ObservedObject var store: WorkoutStore

    var body: some View {
        TabView {
            TrainingHomeView(store: store)
                .tabItem { Label("Train", systemImage: "figure.strengthtraining.traditional") }

            RoutineListView(store: store)
                .tabItem { Label("Routines", systemImage: "list.bullet.rectangle") }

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
    @State private var showingRoutineEditor = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Train")
                            .font(.largeTitle.bold())
                        Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                            .foregroundStyle(.focusedSecondaryText)
                    }

                    if let activeSessionID = store.activeSessionID,
                       let session = store.data.workoutSessions.first(where: { $0.id == activeSessionID }) {
                        FocusedSection(title: "Continue") {
                            FocusedCard {
                                VStack(alignment: .leading, spacing: 14) {
                                    Text(routineName(for: session))
                                        .font(.title3.weight(.semibold))
                                    Text("Started \(session.date, format: .dateTime.month(.abbreviated).day())")
                                        .font(.subheadline)
                                        .foregroundStyle(.focusedSecondaryText)
                                    Button("Continue workout") { selectedSessionID = session.id }
                                        .buttonStyle(AccentButtonStyle())
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    FocusedSection(title: "Start a routine") {
                        if store.data.routines.isEmpty {
                            EmptyRoutineCard { showingRoutineEditor = true }
                        } else {
                            ForEach(store.data.routines) { routine in
                                RoutineLaunchRow(routine: routine) {
                                    do {
                                        let session = try store.startWorkout(routineID: routine.id)
                                        selectedSessionID = session.id
                                    } catch {
                                        // The store keeps the failure state; the current screen remains usable.
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemBackground))
            .navigationDestination(item: $selectedSessionID) { sessionID in
                WorkoutView(store: store, sessionID: sessionID)
            }
            .sheet(isPresented: $showingRoutineEditor) {
                RoutineEditorView(store: store)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingRoutineEditor = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create routine")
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

private struct RoutineLaunchRow: View {
    let routine: Routine
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: "play.fill")
                    .foregroundStyle(.black)
                    .frame(width: 36, height: 36)
                    .background(Color.focusedAccent, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(routine.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("\(routine.exercises.count) exercises")
                        .font(.subheadline)
                        .foregroundStyle(.focusedSecondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.focusedSecondaryText)
            }
            .padding(16)
            .background(Color.focusedSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct EmptyRoutineCard: View {
    let action: () -> Void

    var body: some View {
        FocusedCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Create your first routine")
                    .font(.headline)
                Text("Choose the exercises you want to compare week by week.")
                    .foregroundStyle(.focusedSecondaryText)
                Button("Create routine", action: action)
                    .buttonStyle(AccentButtonStyle())
            }
        }
    }
}
