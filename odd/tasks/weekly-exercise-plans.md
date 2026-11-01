# Weekly exercise plans

Feature specification and task tracking for week-specific muscle-group exercise plans.

## Specs

1. **S1** — User request: "quiero que no muestre los ejercicios automaticamente en la segunda vez, una vez que hayas agregado un ejercicio aunque sea, si no hay ninguno quiero que si aparezca automaticamente. las rutinas deben ser separadas dependiendo la semana"
   Clarification: weekly plans are separate, and the automatic list is only the fallback when the selected week's plan has no exercises.
2. **S2** — Prior request: "agrega la funcionalidad de que si toco en un grupo muscular de la semana actual o cualquiera, automaticamente me muestre los ejercicios de ese grupo, saca el icono de mas de train si no estamos dentro de un grupo muscular."
3. **S3** — Prior request: "si quieres quitar un ejercicio, que sea con otro boton que este a lado de agregar y que solo lo quite de ese entrenamiento y de los que vayan a seguir"

## Tasks

- T1 (S1): Add week-specific persisted exercise plans with backward-compatible loading and tests. Route: inline. Status: verified (`testExistingDataWithoutWeeklyRoutinesRemainsReadable`, weekly-plan unit cases, and `testBackupImportPreservesWeeklyMuscleGroupPlans`; current SwiftPM job-23 passed 52/52). Commit: working tree (not committed because the repository already contains unrelated uncommitted work).
- T2 (S1-S3): Update muscle-group UI to auto-show only when the selected week has no plan, and add/remove exercises within that week's plan. Route: inline. Status: verified in the current source and UI suite; weekly plan and picker cases are included in job-23/job-24 (52/52 unit; 11/11 UI). Commit: working tree (not committed because the repository already contains unrelated uncommitted work).
- T3 (S1-S3): Run focused tests and build verification; reconcile task evidence. Route: inline. Status: verified (SwiftPM job-23 52/52; Xcode UI job-24 11/11; see L6). Commit: working tree (not committed because the repository already contains unrelated uncommitted work).

## Log

- L1: "quiero que no muestre los ejercicios automaticamente en la segunda vez, una vez que hayas agregado un ejercicio aunque sea, si no hay ninguno quiero que si aparezca automaticamente. las rutinas deben ser separadas dependiendo la semana"
- L2: "quiero que no muestre los ejercicios automaticamente en la segunda vez, una vez que hayas agregado un ejercicio aunque sea, si no hay ninguno quiero que si aparezca automaticamente. las rutinas deben ser separadas dependiendo la semana"
- L3: User selected: "Que siga quitada" for the example where an exercise removed in week 1 should remain removed in week 2.
- L4: Added `WeeklyMuscleGroupRoutine` persistence with automatic fallback only when a week's resolved plan is empty; future weeks inherit the latest configured list, and removals are propagated to future saved plans.
- L5: Verification: full `xcodebuild test` passed with 28 tests and 0 failures.
- L6: After the source split, SwiftPM job-23 passed 52/52. Xcode job-24 passed all 11 current UI tests, including `testExercisePickerFiltersAsYouTypeAndAllowsMultipleSelections` and `testCustomExerciseCanBeCreatedFromWeeklyPicker`. These are current-candidate results; historical counts in L5 remain an earlier suite snapshot.
