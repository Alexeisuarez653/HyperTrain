# Architecture

MuscleTrain is organized into visible layers that reflect its current dependency boundaries. This is a file-organization change; it does not alter runtime behavior.

## Layers

| Folder | Responsibility | Main files |
|---|---|---|
| `GymApp/App` | Composition root and app lifecycle | `GymAppApp.swift` |
| `GymApp/Presentation` | SwiftUI screens, navigation, localization helpers, and visual styling | `RootView.swift`, `WorkoutViews.swift`, `Localization.swift`, `FocusedStyle.swift` |
| `GymApp/Application` | Coordinates workout flows and presentation state | `WorkoutStore.swift`, `AppLanguage.swift` |
| `GymApp/Domain` | App data types, repository contract, and progress rules | `Models.swift`, `GymRepository.swift`, `ProgressService.swift` |
| `GymApp/Data` | Persistence and backup adapters | `SwiftDataGymRepository.swift`, `Backup.swift` |
| `GymApp/Resources` | App-owned English and Spanish strings | `en.lproj/Localizable.strings`, `es.lproj/Localizable.strings` |

## Dependency direction

`App` wires the implementations together. `Presentation` uses `Application` and domain types; `Application` depends on the `GymRepository` contract in `Domain`; `Data` implements that contract. Domain code does not depend on SwiftUI or SwiftData.

The active app uses `SwiftDataGymRepository`. It stores the versioned `GymData` payload in a SwiftData snapshot. `GymStore.swift` is a separate file-backed store retained and tested independently; it is not wired into `AppContainer`.

## Language selection

`AppLanguage` defines the Spanish (`es-AR`) default and English (`en`) option. The More picker persists its selection with `@AppStorage`; the root injects the corresponding `Locale` so SwiftUI text, dates, and number formats update together. English and Spanish strings live in `GymApp/Resources/{en,es}.lproj/Localizable.strings`, registered as an Xcode variant group. Localization helpers translate built-in exercise names and metadata while rendering user-authored names verbatim.

## Build targets

The Xcode project groups source files by these physical folders. SwiftPM explicitly lists the files that belong to `GymCore`, so keep `Package.swift` source paths in sync when moving files.

Foundation-only helpers shared by the app and the package tests live in `GymApp/Shared` and are listed in `GymCore` sources. Keep UI-only localization helpers in `Presentation`, which SwiftPM excludes; `AppNumberFormatting` sits in `Shared` so `GymAppTests` can use it without pulling SwiftUI into the package target.
