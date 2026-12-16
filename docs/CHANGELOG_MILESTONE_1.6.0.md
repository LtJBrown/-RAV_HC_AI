# Milestone 1.6.0 — Approach and overwatch planning

## Added
- `rav_fnc_evaluateApproachRoute`: bounded straight-line corridor scoring using 3–6 terrain samples, slope/elevation change, water, road exposure, and up to three side-scoped hostile last-known tracks.
- `rav_fnc_selectOverwatchPosition`: up to seven candidate preferences with terrain adjustment and approximate `checkVisibility` scoring to the selected last-known contact coordinate.
- Route and overwatch result caches with expiry and hard size limits.
- Lateral endpoint alternatives when direct corridor risk is high.
- Mission-side smoke test and expanded diagnostics/performance metrics.

## Updated
- Objective task-position resolver now accepts an optional current group position (existing shorter calls remain compatible).
- Build planning, assignment recovery, and coordinated operation retasking now pass current group position to route evaluation.
- Commander diagnostics and logs report route samples, visible samples, and overwatch candidate outcomes.

## Limits
- Route evaluation samples a straight corridor; it is not engine pathfinding.
- Overwatch visibility is checked against a ground-height approximation of a last-known contact, not a live hostile entity.
- PBO compilation and Arma runtime testing have not been performed in this build environment.
