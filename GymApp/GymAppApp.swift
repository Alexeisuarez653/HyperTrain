import SwiftUI

@main
struct GymAppApp: App {
    @StateObject private var container: AppContainer

    init() {
        _container = StateObject(wrappedValue: AppContainer())
    }

    var body: some Scene {
        WindowGroup {
            if let store = container.workoutStore {
                RootView(store: store)
            } else {
                StartupErrorView(message: container.errorMessage ?? "Unable to open GymApp.")
            }
        }
    }
}

@MainActor
final class AppContainer: ObservableObject {
    let workoutStore: WorkoutStore?
    let errorMessage: String?

    init() {
        do {
            let repository = try SwiftDataGymRepository()
            workoutStore = try WorkoutStore(repository: repository)
            errorMessage = nil
        } catch {
            workoutStore = nil
            errorMessage = "Your local workout data could not be opened."
        }
    }
}

struct StartupErrorView: View {
    let message: String

    var body: some View {
        ContentUnavailableView {
            Label("GymApp unavailable", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        }
        .padding()
    }
}
