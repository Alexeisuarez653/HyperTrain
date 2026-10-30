# Gym App MVP
Native iOS SwiftUI workout tracker with local persistence, reusable routines, calendar history, and exercise progress tracking.
Implementation follows ODD task slices; tests and docs stay with the behavior they describe.

## Specs

- S1: "que pueda agregar ejercicios aparte de los que vengan por defecto, que pueda poner mis pesos que he cargado, en base a eso que me de un 1rm aproximado basado en la ciencia, que pueda tener seguimiento de cuanto cargo."
- S2: "2- por ahora solo yo la usaria."
- S3: "3- que pueda poner mis pesos, seguimiento basado en semana, tipo como lo hacen la mayoria de apps de gym, que cuando crees un nuevo entrenamiento, en la nueva semana te aparezca a un lado de las series vacias de esa semana, te aparezca lo que cargaste la semana pasada, e importante que tenga persistencia local en iphone." Correction: "los ejercicios dependen: son de categorias: pierna, pecho, biceps y triceps, no hay que mezclar los ejercicios de un grupo especifico con otro, aunque los de hombro si los pongo en categoria de pecho. ahora, los dias no importan realmente, ese es el problema de esa app, no me muestra el verdadero peso que hice la sesion anterior, me muestra la que quiere"
- S4: "4. por ahora solo app en kotlin multiplatform o tal vez mejor en ios, con Xcode."
- S5: "5. no necesito eso por ahora, la persistencia es indispensable."
- S6: "6-quiero que investigues el lenguaje visual de la app de simmetry, hevy, strong, las principales apps de gimnasio"
- S7: "ios 17 esta bien, el focuses log esta bien, que tambien este el tema de calendario pero para hacerlo mas facil, que por defecto cuando creas en la semana, que jale automaticamente el dia gracias a la fecha del telefono para evitar estar poniendola manualmente, aunque se pueda hacer de igual manera por si el entrenamiento fue de una fecha anterior, aparte que se vea el historial de pesos para poder saber el progreso de cada ejercicio"
- S8: "por supuesto, eso lo dejaremos para despues, con la arquitectura que elegiste es mas facil agregar nuevas funcionalidades aunque sean algo grandes?"

## Tasks

- T1 — S1-S5,S7 — Implement domain models, SwiftData persistence, Codable backup, and repository boundary — commit: 4506b32
- T2 — S1,S3,S7 — Implement default/custom exercises, reusable routines, workout logging, automatic/editable dates, category-aware exercise organization, and exercise-specific previous-session comparison — commit: f6aa819
- T3 — S1,S3,S7 — Implement calendar, exercise history, load/volume/estimated-1RM progress, and body-weight tracking — commit: 96b865b
- T4 — S6,S7 — Implement the Focused Log visual system and SwiftUI screens with accessible native interaction patterns — commit: f9a5dfc
- T5 — S1-S7 — Verify behavior with focused tests, build checks, and persistence/backup round trips — commit: 421dcba

## Log

- L1: "por supuesto, ahora con todo esto planeado, ya es hora de que empieces a trabajar?"
- L2: The user authorized initializing Git so implementation can proceed with reviewable ODD work-unit commits.
- L3: The user selected iOS 17, the Focused Log direction, automatic current-device dates with manual editing for historical workouts, a calendar, and per-exercise load history.
- L4: The user confirmed that larger future features should remain addable through the repository/domain architecture and that advanced set features are deferred.
- L11: "los ejercicios dependen: son de categorias: pierna, pecho, biceps y triceps, no hay que mezclar los ejercicios de un grupo especifico con otro, aunque los de hombro si los pongo en categoria de pecho. ahora, los dias no importan realmente, ese es el problema de esa app, no me muestra el verdadero peso que hice la sesion anterior, me muestra la que quiere"
- L5: T1 verification evidence: `swift test --build-path /tmp/gymapp-build` passed 10 tests; `xcodebuild -project GymApp.xcodeproj -scheme GymApp -sdk iphonesimulator -destination 'id=7EE21552-AC65-4B1E-AC97-F93468017D91' CODE_SIGNING_ALLOWED=NO build` passed. The default in-repository Swift test build hit a macOS resource-fork signing issue, so the passing test run used an external build path.
- L6: T2 verification evidence: `swift test --build-path /tmp/gymapp-build` passed 14 tests; the iOS 17 simulator build passed. T2 covers default/custom exercises, routines, manual or current-date sessions, blank target sets, previous-session lookup, and completed-set validation.
- L7: T3 verification evidence: `swift test --build-path /tmp/gymapp-build` passed 18 tests; the iOS 17 simulator build passed. T3 covers Epley estimated 1RM, exercise load/volume history, calendar day summaries, and body-weight records.
- L8: T4 verification evidence: the iOS 17 simulator build passed; a simulator screenshot at `.impeccable/review/focused-log-home.png` shows the dark Focused Log home state with native tab navigation, a one-action empty routine state, and the lime action tint. The surface brief is `.impeccable/surfaces/gymapp-gymappapp-swift.md` and the durable visual system is `DESIGN.md`.
- L9: T5 verification evidence: `swift test --build-path /tmp/gymapp-build` passed 18 tests; `xcodebuild -project GymApp.xcodeproj -scheme GymApp -destination 'id=7EE21552-AC65-4B1E-AC97-F93468017D91' -derivedDataPath /tmp/gymapp-derived CODE_SIGNING_ALLOWED=NO test` passed 18 tests; the iOS 17 simulator build passed; default and accessibility Dynamic Type screenshots were captured. The first Xcode test attempt failed because package-only tests imported `GymCore` in the app target; conditional imports and testability were corrected in 421dcba before the passing run.
- L10: T2 correction evidence: previous-session lookup now ignores routine/day labels, selects the most recent completed occurrence of the same exercise across routines, and ignores newer incomplete occurrences. SwiftPM passed 19 tests and the iOS 17 simulator build passed in f6aa819.
