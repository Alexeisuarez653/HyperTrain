# Effort Baseline Import
Import recent Effort screenshot values as undated exercise references without inventing workout dates.
Implementation follows ODD task slices; raw workout sessions remain date-based.

## Specs

- S1: "si por favor"
- S2: "los ejercicios dependen: son de categorias: pierna, pecho, biceps y triceps, no hay que mezclar los ejercicios de un grupo especifico con otro, aunque los de hombro si los pongo en categoria de pecho. ahora, los dias no importan realmente, ese es el problema de esa app, no me muestra el verdadero peso que hice la sesion anterior, me muestra la que quiere"

## Tasks

- T1 — S1-S2 — Add undated exercise baselines with backward-compatible persistence and backup — route: inline — commit: a20daa5
- T2 — S1-S2 — Use the latest completed session or undated baseline for exercise comparison — route: inline — commit: a20daa5
- T3 — S1-S2 — Seed the screenshot-derived exercises and category metadata without creating dated sessions — route: inline — commit: a20daa5
- T4 — S1-S2 — Verify migration, baseline lookup, screenshot data, and simulator build — route: inline — commit: a20daa5

## Log

- L1: "si por favor"
- L2: The user selected "Agregar categoría Espalda" for Jalón al pecho, Pullover, Seated row, and Remo apoyado.
- L3: a20daa5 verification evidence: undated baselines were added to Codable/SwiftData-backed GymData without changing the schema version; old data without `exerciseBaselines` decodes with an empty list; backup merge includes baselines; screenshot-derived seed values populate the exercise categories and fallback comparison. SwiftPM and Xcode tests each passed 21 tests; the iOS Simulator build passed.
