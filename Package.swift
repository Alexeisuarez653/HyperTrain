// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GymApp",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GymCore", targets: ["GymCore"])
    ],
    targets: [
        .target(
            name: "GymCore",
            path: "GymApp",
            exclude: [
                "CalendarHistoryView.swift",
                "FocusedStyle.swift",
                "GymAppApp.swift",
                "MoreView.swift",
                "ProgressViews.swift",
                "RootView.swift",
                "RoutineViews.swift",
                "WorkoutViews.swift"
            ],
            sources: [
                "Data/Backup.swift",
                "Domain/GymEntry.swift",
                "Domain/GymRepository.swift",
                "Data/GymStore.swift",
                "Domain/Models.swift",
                "Data/SwiftDataGymRepository.swift",
                "Application/AppLanguage.swift",
                "Application/WorkoutStore.swift",
                "Application/WorkoutStore+WeeklyPlans.swift",
                "Application/WorkoutStore+Deletion.swift",
                "Application/WorkoutStore+History.swift",
                "Domain/CalendarProgress.swift",
                "Domain/ProgressService.swift",
                "Shared/AppEntryHapticGate.swift",
                "Shared/MotivationPhraseCatalog.swift",
                "Shared/TypewritingAnimationPhase.swift"
            ]
        ),
        .testTarget(
            name: "GymStoreTests",
            dependencies: ["GymCore"],
            path: "GymAppTests"
        )
    ]
)
