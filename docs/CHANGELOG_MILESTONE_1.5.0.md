# Milestone 1.5.0 — Terrain-aware tactical positioning

## Added
- `rav_fnc_selectTacticalPosition`: bounded local terrain candidate generation and scoring.
- Water exclusion and sampled slope rejection.
- Cover scoring from terrain buildings, trees, bushes, rocks, walls, bunkers, and hides.
- Relative elevation and road exposure scoring with role-specific weights.
- Enemy last-known-track spacing for assault, support, and reserve task positions.
- 30-minute cached selections with a 256-entry cap.
- Commander-cycle positioning telemetry and diagnostics reporting.
- Terrain-positioning smoke test and updated coordinated-operation assertions.

## Updated
- `rav_fnc_getObjectiveTaskPosition` now terrain-adjusts geometric role destinations.
- `rav_fnc_runCommander` resets and publishes per-cycle terrain-selection metrics.
- Diagnostics reports selector metrics and cache size.
- README, tactical doctrine, roadmap, and regression plan now describe terrain-aware behavior and its limits.

## Limitations
- No line-of-sight, concealment, ballistic, firing-position, or route-pathability guarantee.
- No PBO compilation or in-game testing performed in this environment.
