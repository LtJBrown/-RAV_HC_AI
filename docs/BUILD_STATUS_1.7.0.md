# Build Status — 1.7.0 Adaptive Movement and Route Recovery

## Baseline
- Live GitHub `main` checked at commit `4ab2c38d42f54cc9dcb661c74046d066c4a739a7` on 2026-12-16.
- Baseline includes 1.6.0 approach-route and overwatch planning.

## Included
- Adaptive movement assessment for active objective assignments.
- Combat-aware pause timing and resumed movement grace period.
- Per-cycle movement counters published through `rav_core_state`.
- Coordinator preserves an active recovery waypoint and uses its matching 60 m arrival radius.
- Six-candidate lateral route recovery planner with bounded route/terrain evaluation.
- Hard cap of three route-recovery planning calls per commander cycle.
- One intermediate recovery waypoint that restores the original task after reaching the detour.
- Route recovery/movement diagnostics and mission smoke test.

## Validation
- 63 SQF source/test files passed structural, string/comment, and delimiter checks.
- 7 addon configurations and 7 component headers passed structural checks.
- All 56 CfgFunctions registrations matched 56 function source files.
- All 52 internal `rav_fnc_*` references resolved to registered functions.
- All 7 addon PBO prefixes matched their configured virtual function paths.
- Both core pre-init version values report `1.7.0-dev`; `mod.cpp` reports `1.7.0`.
- No static validation errors or warnings were reported.
- Patch archive integrity checked after packaging.
- PBO compilation, Arma startup, hosted multiplayer, and dedicated-server runtime tests were not performed.
