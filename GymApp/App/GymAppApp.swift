import SwiftUI
import UIKit
import WidgetKit

@main
struct GymAppApp: App {
    @StateObject private var container: AppContainer
    @AppStorage(AppLanguage.preferenceKey) private var selectedLanguage = AppLanguage.defaultLanguage.rawValue
    @State private var isShowingLaunchScreen = true

    private var appLocale: Locale {
        Locale(identifier: AppLanguage.resolve(selectedLanguage).localeIdentifier)
    }

    init() {
        let language = UserDefaults.standard.string(forKey: AppLanguage.preferenceKey)
            ?? AppLanguage.defaultLanguage.rawValue
        SharedAppSettings.defaults.set(language, forKey: AppLanguage.preferenceKey)
        _container = StateObject(wrappedValue: AppContainer())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if isShowingLaunchScreen {
                    MuscleTrainLaunchView()
                        .transition(.opacity)
                } else if let store = container.workoutStore {
                    RootView(store: store)
                        .transition(.opacity)
                } else {
                    StartupErrorView(message: container.errorMessage ?? "Unable to open MuscleTrain.")
                        .transition(.opacity)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                withAnimation(.easeOut(duration: 0.3)) {
                    isShowingLaunchScreen = false
                }
            }
            .environment(\.locale, appLocale)
            .onChange(of: selectedLanguage) { _, newValue in
                SharedAppSettings.defaults.set(newValue, forKey: AppLanguage.preferenceKey)
                WidgetCenter.shared.reloadAllTimelines()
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
            let isUITesting = ProcessInfo.processInfo.arguments.contains("--ui-testing")
            let repository = try SwiftDataGymRepository(inMemory: isUITesting)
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
            Label("MuscleTrain unavailable", systemImage: "exclamationmark.triangle")
        } description: {
            localizedError(message)
        }
        .padding()
    }
}
