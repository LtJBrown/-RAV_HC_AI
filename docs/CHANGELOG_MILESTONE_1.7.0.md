# Milestone 1.7.0 — Adaptive movement and route recovery

## Added
- `rav_fnc_assessAssignmentMovement`: evaluates leader displacement, distance-to-task change, mounted state, combat behavior, role, and time without measurable progress.
- `rav_fnc_planRouteRecovery`: evaluates up to six lateral intermediate points using terrain selection and two sampled route legs.
- Combat-aware movement states: MOVING, WAITING, COMBAT_PAUSE, STALLED, and route-recovery/retry states.
- One intermediate route-recovery waypoint for a stalled assignment, retaining the original tactical destination and restoring it when the intermediate point is reached.
- Diagnostics for recovery record integrity, movement states, active recoveries, combat pauses, and recovery metrics.
- Global budget of three route-recovery planning queries per commander cycle to bound worst-case server workload.

## Changed
- Replaced the fixed 240-second / 40-metre progress check with adaptive timeouts and movement displacement checks. Mounted groups and long routes receive a larger grace window.
- Combat pauses no longer erase all historical movement timing. When combat ends, the group receives a fresh progress window.
- Existing waypoint retry and terminal-failure behavior remains as a fallback when no acceptable recovery point is found.

## Safety and limits
- Server-only; no remote commands to non-local groups.
- Uses last-known side-scoped intelligence only.
- Route checks remain bounded terrain-risk heuristics, not Arma pathfinding or a guarantee of traversability.
- Only one route-recovery detour is attempted per assignment lifecycle; standard retry/cooldown behavior remains after that.
- A maximum of three recovery-planning queries run per commander cycle; additional stalled assignments use existing waypoint retry behavior until the next cycle.
- PBO compilation and in-game validation are still required.
