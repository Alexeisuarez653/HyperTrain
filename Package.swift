// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GymApp",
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
                "Backup.swift",
                "GymEntry.swift",
                "GymRepository.swift",
                "GymStore.swift",
                "Models.swift",
                "SwiftDataGymRepository.swift",
                "WorkoutStore.swift",
                "ProgressService.swift"
            ]
        ),
        .testTarget(
            name: "GymStoreTests",
            dependencies: ["GymCore"],
            path: "GymAppTests"
        )
    ]
)
