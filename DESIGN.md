# MuscleTrain Design System

## World

MuscleTrain uses a dark, focused workout-log interface for one-handed use in a gym. Native iOS navigation and controls stay recognizable; the product identity comes from graphite surfaces, the user-provided flexed-arm logo on launch and beside the app name in the training header, a lime action tint, dense set-entry rows, and quiet previous-session references. The header shares the continuous dark surface, without a contrasting bar.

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
- Each completed set is persisted immediately. A set completes when both weight and repetitions are entered and the row loses focus — tapping another field, another set, or Done on the keyboard. Typing alone never completes a set, so intermediate values are never recorded as complete. Completing a set gives a light checkmark pulse and a light haptic; editing its weight or repetitions immediately returns it to incomplete. The trailing check remains as a manual override, and finishing the workout completes any set that already has weight and repetitions. The full workout-completion celebration remains a separate, higher-intensity event.
- Adding a set is reversible. When an exercise has more than one set, its card offers Remove set, which removes the most recent set and renumbers the remaining ones. A set that already holds a weight, repetitions, or a completed check asks for destructive confirmation first; an untouched accidental set is removed immediately. An exercise always keeps at least one set. Set rows enter with a brief opacity and 6pt upward offset and leave with a brief opacity/4pt collapse; focus, scroll position, and keyboard remain unchanged.
- Motion uses short state-linked transitions: accent buttons scale to 0.98 while pressed, in-progress workout cards and revealed Progress rows move only a few points with opacity, and Calendar month changes use a small directional 14pt offset. Calendar activity rows do not animate when the month changes; Progress charts reveal once with opacity without interpolating workout values. Reduce Motion removes spatial offsets, keeps a short opacity/state feedback, and disables the accent-button scale. Native navigation, sheets, and confirmations remain native. Month navigation crossfades the calendar grid without shifting the activity history; exercise groups can still be expanded and collapsed.
- Starting a workout gives one medium impact haptic. Completing a workout keeps its separate 2.6-second drawing celebration and one success notification; there is no repeated pulse train tied to the drawing. The existing launch haptic remains unchanged.
- The current exercise screen keeps the previous equivalent session visible without a navigation detour.
- The training screen shows today's date and summarizes the current week's sessions by Pierna, Pecho, Espalda, Hombro, and Tríceps. It has no week selector; Calendar owns navigation across dates and weeks. Selecting a group shows its sessions and starts a routine using only exercises from that group. Unfinished workouts for different groups coexist: Train lists all of them under Continue, and a group detail offers Continue for its own in-progress workout instead of starting another.
- Reduce Motion shows the complete MuscleTrain name immediately and keeps the dashed ring static.
- Spanish is the default interface language, with a persistent English choice in More. The selected locale formats dates and numbers; the MuscleTrain brand remains unchanged.
- Navigation bars use a short system-background gradient so scroll content fades gently beneath them while native large-title collapse stays intact.

## Launch motion

The launch view reveals “MuscleTrain” character by character beside the supplied logo and remains visible for about three seconds. Its rounded-square dashes sit just outside the logo tile and travel continuously through an angular gradient of amber, coral, and muted plum, making the square silhouette prominent. Launch and accessibility copy follow the selected in-app language; the product name and logo do not change. The typewriter and `StrokeStyle.dashPhase` motion adapt examples from [open-swiftui-animations](https://github.com/amosgyamfi/open-swiftui-animations) and [dashPhase.gif](https://github.com/amosgyamfi/open-swiftui-animations/blob/master/GIF_Previews/dashPhase.gif); no third-party dependency is added. Reduce Motion shows the full name and a static rounded-square outline.
