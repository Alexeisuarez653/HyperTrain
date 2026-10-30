# GymApp Design System

## World

GymApp uses a dark, focused workout-log interface for one-handed use in a gym. Native iOS navigation and controls stay recognizable; the product identity comes from graphite surfaces, a lime action tint, dense set-entry rows, and quiet previous-session references.

## Color

- `focusedAccent`: RGB 184, 242, 61 — active actions, completed sets, selected tab state.
- `focusedSecondaryText`: white at 62% opacity — dates, previous-session references, supporting metadata.
- `focusedSurface`: white at 7% opacity — exercise and routine surfaces over the system background.
- Primary text: native iOS `.primary` — current values and headings.
- Error text: native semantic red — validation and startup failures.

## Typography

Use the system San Francisco typeface and Dynamic Type. Large titles identify top-level screens; headlines label exercises and routines; captions carry previous-session values and metadata. Do not hard-code font sizes for user-facing text.

## Layout and components

- 20pt outer content padding on scrollable feature screens.
- 16pt internal padding for focused surfaces.
- 12–14pt continuous corner radii.
- 44pt minimum interactive controls.
- Native `TabView`, `NavigationStack`, `List`, `Form`, `DatePicker`, `Picker`, and `Chart` components.
- The signature component is the paired set row: editable current weight/repetitions on the left, previous-session value on the right, and a completion control at the trailing edge.

## Interaction

- New workouts default to the phone's current date.
- Historical dates remain editable through a native graphical date picker.
- Each completed set is persisted immediately.
- The current exercise screen keeps the previous equivalent session visible without a navigation detour.
- Reduce Motion and Dynamic Type are delegated to native SwiftUI behavior.
