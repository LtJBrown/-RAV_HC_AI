# Tactical doctrine — 1.3.0

RAV 1.3.0 turns objective posture recommendations into bounded movement and group-setting behavior. It remains a tactical task layer, not a full combined-arms command simulation.

## Decision inputs

Each objective assessment combines:
- Friendly living unit count within 1,500 m.
- Hostile contact strength, confidence, category weight, position uncertainty, and distance falloff within 5,000 m.
- The highest-contribution hostile contact with at least 0.30 confidence as the possible attack track.

The force ratio is estimated friendly units divided by weighted hostile threat. This is a planning heuristic; it is not an estimate of lethality, training, ammunition, terrain, or actual combat power.

## Posture thresholds

| Posture | Rule | Action |
|---|---|---|
| DEFEND | Threat >= 0.75 and force ratio < 0.75 | Send assigned groups to separate positions on a configurable ring around the objective. Apply AWARE / YELLOW / LIMITED / WEDGE. |
| REINFORCE | Threat >= 0.75 and force ratio < 1.35 | Concentrate assigned groups at the objective centre. Apply AWARE / YELLOW / NORMAL / WEDGE. Automatic reserve requests remain governed by the reinforcement subsystem. |
| ATTACK | Threat >= 0.75, force ratio >= 1.35, and attack track confidence >= 0.30 | Move toward the strongest confidence-weighted last-known hostile position. Apply AWARE / RED / FULL / LINE. |
| HOLD | No actionable attack condition | Preserve the assignment's current task position; new assignments go to the objective centre. Apply AWARE / YELLOW / LIMITED / WEDGE. |

The thresholds are deliberately exposed in source for future calibration. They have not yet been balanced through Arma runtime testing.

## Defensive ring geometry

Groups are assigned stable mission-local defense slots. Slot angles are evenly distributed around the objective; the default ring radius is 150 m. `surfaceIsWater` is used as a basic safety check and a water candidate falls back to the objective centre. This is not terrain-aware emplacement selection: it does not evaluate cover, line of sight, slope, buildings, roads, or enemy approach routes.

Mission objective registration supports an eighth optional argument for defensive ring radius:

```sqf
["OBJ_ALPHA", west, getMarkerPos "obj_alpha", 75, 4, 10000, 125, 200] call rav_fnc_registerObjective;
```

The seventh argument remains arrival radius. Existing six- and seven-argument calls remain compatible.

## Dynamic posture changes

The assignment lifecycle checks the latest objective decision each commander cycle. A changed posture is applied to the server-local AI group and forces the RAV waypoint to be recreated so waypoint-level behavior/combat/speed settings cannot remain stale when the new destination is within 50 m of the old one. ATTACK target movement is ignored until it moves more than 50 m and a 120-second retarget interval has elapsed, reducing route churn from noisy contact reports. HOLD does not drag a group back to the objective centre when the objective marker moves; the group keeps its current task position.

On release, cancellation, or terminal route failure, RAV restores the group's original behavior, combat mode, speed mode, and formation when the group is server-local and still has living units. If the group is not local, cleanup remains deferred by the assignment lifecycle.

## Current limits

- Defensive positions are geometric offsets, not terrain-analysed strongpoints.
- ATTACK does not use direct target assignments, suppressive fire, flanking, artillery, CAS, or air tasking.
- The force ratio is an approximate unit-count heuristic.
- Hostile positions remain last-known intelligence tracks; RAV does not read live enemy positions for this planning step.
- Headless-client locality handoff is not implemented.
- PBO compilation and in-game behavior tests are still required.
