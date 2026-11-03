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
                "App/GymAppApp.swift",
                "Presentation/CalendarHistoryView.swift",
                "Presentation/FocusedStyle.swift",
                "Presentation/Localization.swift",
                "Presentation/MoreView.swift",
                "Presentation/ProgressViews.swift",
                "Presentation/RootView.swift",
                "Presentation/RoutineViews.swift",
                "Presentation/WorkoutViews.swift",
                "Presentation/MuscleTrainLaunchView.swift",
                "Presentation/WeeklyMuscleGroupViews.swift",
                "Presentation/WorkoutMotivationViews.swift",
                "Resources",
                "Assets.xcassets",
                "GymApp.entitlements"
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
                "Shared/AppNumberFormatting.swift",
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
