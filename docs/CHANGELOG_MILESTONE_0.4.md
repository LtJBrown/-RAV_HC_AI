# Milestone 0.4 — Autonomous reconnaissance

## Added
- `rav_fnc_scanContacts` queries server-local friendly AI group leaders using `targetsQuery` and `targetKnowledge`.
- Contacts use Arma last-known positions and uncertainty, not the hostile entity current position.
- Automatic contacts are side-scoped and expire after 45 seconds without refresh.
- Strength counts distinct observed hostile entities, not the hidden enemy group roster.
- Commander cycle runs reconnaissance before pruning and tactical assessment.

## Changed
- `rav_fnc_reportContact` accepts an optional eighth argument, `observerSide`. Existing seven-argument calls remain valid and create global reports (`sideUnknown`).
- Objective assessment filters side-scoped contacts to the objective's side.

## Not implemented
- Player-group sensors, headless-client sensors, contact classification, sensor fusion, uncertainty-area visualization, and runtime validation.

## Validation
Source reviewed for function registration and call flow. No Addon Builder PBO build or in-game test has been performed.
