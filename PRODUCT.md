# Product

The app's product name is MuscleTrain. Use the user-provided flexed-arm logo on the branded launch screen.

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack

SwiftUI

## Users

A single person who trains at a gym and wants to keep a personal record of exercise loads and body weight.

## Product Purpose

Record lifting loads for individual exercises and body-weight measurements, then review that history over time.

## Positioning

A simple personal training log centered on fast entry, local history, and a portable backup rather than coaching, social features, or gamification.

## Operating Context

The app is used on an iPhone during or around gym sessions. Body-weight entries may be added outside the gym. The initial release is for personal use and does not require cloud sync.

## Capabilities and Constraints

- Record exercise name, load, unit, and date.
- Record body weight, unit, and date.
- Store records in a versioned local SwiftData store behind a repository boundary.
- Allow the user to export and restore a portable Codable JSON backup. Restoring merges records by identifier and does not delete existing history.
- Cloud synchronization is out of scope for the initial version.
- Support iOS 17 and later.
- Offer neutral Spanish copy by default and English as a persistent in-app language choice. Use the `es-AR` locale for Spanish date formatting, and format decimal weights with a period (for example, `2.5`). Localize app-owned copy and built-in exercise labels, and preserve user-authored routines, exercise names, and workout records.
- The user plans to test on a personal iPhone without an Apple Developer Program membership. Apple Personal Team provisioning may expire after seven days and require rebuilding and reinstalling the app.
- The first release uses a dark Focused Log visual direction: fast set entry, previous-session comparison, calendar activity, exercise progress history, and a current-week summary for Pierna, Pecho, Espalda, Hombro, and Tríceps.
- The Train summary shows today's date and the current week's muscle-group cards without a week selector; Calendar handles navigation across dates and weeks. A muscle-group detail shows matching workouts and starts routines with only exercises from that group. Starting a workout for another muscle group keeps every unfinished session available: Train lists each in-progress workout under Continue, and a group detail offers Continue for its own unfinished workout instead of starting another.
- Local records must not be treated as safe after the user deletes the app; backup export is part of the initial scope.

## Brand Commitments

- Use the MuscleTrain logo and app name together in the training screen's top header, blended into the same dark surface rather than separated by a contrasting bar. The user's Symmetry screenshot is a placement reference for that brand lockup only; do not copy its other visible content or features.
- Prioritize simple logging; the broader reference app's AI coaching, exercise ranks, social features, and automatic training plans are not part of the initial scope.

## Evidence on Hand

- Reference: the user-provided Symmetry screenshot shows a compact logo-and-name header on a continuous dark surface. MuscleTrain's supplied flexed-arm logo is stored in `GymApp/Assets.xcassets/MuscleTrainLogo.imageset/`.

## Product Principles

- Make recording a weight faster than browsing for a feature.
- Keep the user's history local and make a portable backup easy to create.
- Use familiar native iOS controls and accessible text sizing.
