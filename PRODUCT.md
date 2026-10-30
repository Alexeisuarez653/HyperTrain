# Product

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
- The user plans to test on a personal iPhone without an Apple Developer Program membership. Apple Personal Team provisioning may expire after seven days and require rebuilding and reinstalling the app.
- The first release uses a dark Focused Log visual direction: fast set entry, previous-session comparison, calendar activity, and exercise progress history.
- Local records must not be treated as safe after the user deletes the app; backup export is part of the initial scope.

## Brand Commitments

- The user likes the style and functionality of Symmetry: Gym Workout Tracker as a reference. Use its dark, focused workout-tracking feel as inspiration, while keeping this app's identity and screens original.
- Prioritize simple logging; the broader reference app's AI coaching, exercise ranks, social features, and automatic training plans are not part of the initial scope.

## Evidence on Hand

- Reference: [Symmetry: Gym Workout Tracker on the App Store](https://apps.apple.com/us/app/symmetry-gym-workout-tracker/id6474446718), viewed October 29, 2026. Its public listing and screenshots show workout logging, weight tracking, and a dark interface. No user-provided logo or brand assets are available.

## Product Principles

- Make recording a weight faster than browsing for a feature.
- Keep the user's history local and make a portable backup easy to create.
- Use familiar native iOS controls and accessible text sizing.
