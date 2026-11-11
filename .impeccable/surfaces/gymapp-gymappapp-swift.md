---
version: 1
slug: "gymapp-gymappapp-swift"
primary_target: "GymApp/GymAppApp.swift"
related_targets: []
---

## Scope
Operate-mode native iOS workout logging surface for the MuscleTrain MVP, including its branded launch screen.

## Audience and task
A single person records a workout during a gym session on an iPhone. The primary job is entering completed sets quickly while seeing the comparable prior session without leaving the exercise.

## Constraints
Use native SwiftUI controls, Dynamic Type, 44pt touch targets, accessible contrast, and the user's current device date by default. Allow manual date correction for historical sessions. Keep advanced set features deferred.

## Direction contract

THESIS: Focused Log makes the current set the center of the screen and treats the prior session as a quiet measuring reference; it refuses the generic dashboard that makes the user browse before recording.

OWN-WORLD: A dark graphite shell, warm white text, muted slate secondary information, and one electric lime tint for active/completed state. Dense exercise sections use native list and form geometry, with consistent 12pt radii and restrained depth.

STORY: The user opens a routine, starts today's session automatically, sees each exercise with blank current inputs and last-session values beside them, completes sets, and later reads the same exercise's load, volume, and estimated 1RM history.

FIRST VIEWPORT: The active workout screen opens with the routine title, today's date, and a prominent continue/finish action. The first exercise section occupies the main viewport with current set rows, previous-session values, and a clear completion control; navigation remains a standard iOS tab bar.

FORM: Focused Log, pinned by the user; seed: none (user-pinned). The signature move is the paired set row: current editable fields on the left and the previous-session reference aligned on the right.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Unresolved decisions
Exact chart styling and optional rest-timer placement are deferred; they must not compete with the set-entry flow.
