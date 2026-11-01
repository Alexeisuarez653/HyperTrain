# App language settings
Spanish and English in-app localization with a persistent user-selected language.
Spanish is the default; app-owned copy and locale-aware dates follow the selection.
User-authored routines, exercise names, and workout records remain unchanged.

## Specs

- S1: "estas mezclando el ingles y espanol en la app, homogenizalo en español" — All app-authored interface text is Spanish by default; English remains available as an in-app language choice. Include screen labels, actions, empty states, validation and error messages, accessibility labels, and app-provided exercise/catalog labels.
- S2: "haz opcion de configuracion en more para cambiar el idioma" — The More tab contains a language setting. Selection persists across launches and updates the entire interface, including locale-aware dates and numbers, without changing stored user data.

## Tasks

- T1 — S2 — Add a persisted Spanish/English preference in Application and a More picker; inject the selected locale at the app root — route: inline — status: verified (L7 and L10; the simulator showed Spanish by default and retained English across relaunch) — Commit: pending under the authorization in `odd/tasks/commit-scope-isolation.md` T8.
- T2 — S1,S2 — Localize app-owned copy, errors, accessibility text, and built-in exercise metadata in English and Spanish — route: inline — status: verified (L9 localization/catalog audit and bilingual resources) — Commit: pending under the authorization in `odd/tasks/commit-scope-isolation.md` T8.
- T3 — S1,S2 — Verify both language paths and persistence, update product/design documentation, and record evidence — route: inline — status: verified (L10-L11; current SwiftPM job-23 passed 52/52 and current Xcode UI job-24 passed 11/11) — Commit: pending under the authorization in `odd/tasks/commit-scope-isolation.md` T8.

## Log

- L1: "estas mezclando el ingles y espanol en la app, homogenizalo en español y luego haz opcion de configuracion en more para cambiar el idioma"
- L2: Decision: Spanish (Argentina locale for dates and number formatting) is the initial language; English is the alternate because both languages are already present in the app. Localize built-in labels, but do not rewrite user-entered exercise/routine names or workout history.
- L3: Exploration: UI text is hard-coded across `GymApp/Presentation`, launch copy is in `GymApp/App/GymAppApp.swift`, and there is no existing localization resource. SwiftUI localizes string literals through `LocalizedStringKey`; a `String` variable requires an explicit localized key. A scoped `Locale` can be injected through the SwiftUI environment.
- L4: The configured `gentle-ai-explore` subagent failed before returning evidence; its unavailable result will not be retried. The parent continued with bounded local source inspection.
- L5: T1 RED observed: `swift test --build-path /tmp/gymapp-build` fails because `AppLanguage` is not yet defined.
- L6: T1 core GREEN: `swift test --build-path /tmp/gymapp-build` passes 25 tests after adding the language model; Xcode UI compilation is still pending.
- L7: T1 complete: `swift test --build-path /tmp/gymapp-build` and the iOS simulator `xcodebuild ... test` both pass 25 tests. The root injects the saved locale; More now stores an `AppStorage` selection.
- L8: Final catalog audit found Effort baseline exercises are intentionally `isDefault: false` so their user-provided names remain verbatim, but their standardized muscle-group metadata (such as `Legs` and `Chest`) is app-owned and still needs localization. T2 reopened for metadata display only; exercise names and stored records remain unchanged.
- L9: T2 complete: recognized group and equipment metadata now localize regardless of exercise provenance, while user-entered exercise names remain verbatim. Added missing translations for Spanish catalog labels. Audit covers 132 keys per language, eight built-in exercise names, and 18 metadata labels; SwiftPM and Xcode suites pass 25/25.
- L10: Final iPhone 16 simulator run: clearing `preferredAppLanguage` showed Spanish by default; setting it to `en` showed English and retained that locale after termination and relaunch. The preference was set through simulator defaults; final home captures under `.impeccable/review/localized-final-*` show Spanish and English copy and date formats.
- L11: T3 documentation and verification complete: `PRODUCT.md`, `DESIGN.md`, and `ARCHITECTURE.md` describe language selection and localization. `.strings` lint, static localization audit, `git diff --check`, SwiftPM (25/25), and Xcode simulator tests (25/25) pass.
- L12: Current source-separated candidate verification: SwiftPM job-23 passed 52/52 and Xcode job-24 passed 11/11 UI tests. The direct Spanish-default/English-selection/English-after-relaunch evidence remains the simulator verification in L10; this reconciliation adds no language behavior.
