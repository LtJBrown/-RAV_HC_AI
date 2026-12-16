# Tactical doctrine — RAV 1.3.0–1.6.0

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

## Terrain-aware position selection (1.5.0)

The preferred geometric position for each role is passed through `rav_fnc_selectTacticalPosition`. The selector creates a deterministic candidate set containing the preferred point and two rings of eight offsets (17 maximum candidates). Candidates are rejected when over water or when the sampled terrain slope exceeds 45 percent. Remaining candidates are scored using nearby terrain objects (`BUILDING`, `HOUSE`, `BUNKER`, `TREE`, `SMALL TREE`, `BUSH`, `ROCK`, `ROCKS`, `WALL`, and `HIDE`), local slope, relative elevation, distance from the preferred point, road exposure, near-building clearance, and role-specific distance from the hostile last-known track.

Selections are cached for 30 minutes with a 256-entry cap. The commander records query count, cache hits, evaluated candidates, water/slope rejections, and no-safe-candidate results. This limits repeat work for stable task positions.

The selector improves terrain suitability; it does not compute line of sight, concealment from actual hostile observers, bullet trajectories, building firing positions, road network reachability, or path cost. The generated result remains a waypoint destination for Arma AI pathfinding. If a role-specific position has no acceptable land candidate, the resolver retries near the objective centre. If that also fails, the selector reports `NO_SAFE_LAND_CANDIDATE`; the outer assignment lifecycle retains its pre-existing objective-position fallback, which should be manually reviewed for water or extreme terrain objectives.

## Current limits

- Terrain-selected positions are not guaranteed strongpoints or pathable positions.
- ATTACK does not use direct target assignments, suppressive fire, flanking, artillery, CAS, or air tasking.
- The force ratio is an approximate unit-count heuristic.
- Hostile positions remain last-known intelligence tracks; RAV does not read live enemy positions for this planning step.
- Headless-client locality handoff is not implemented.
- PBO compilation and in-game behavior tests are still required.


## Coordinated elements (1.4.0)

Assignments at the same objective are ranked deterministically by current living unit count, with a small bonus for a group containing mounted personnel. The stable RAV group key breaks ties. Roles are recalculated each commander cycle:

| Posture | Role | Task behavior |
|---|---|---|
| ATTACK | ASSAULT | Moves toward the selected last-known hostile track. |
| ATTACK | SUPPORT | Moves to a lateral support position offset from the selected track. |
| ATTACK | RESERVE | Stages between the objective and hostile track at staggered lateral positions. |
| DEFEND | SECURITY / DEFENDER | Holds separated defensive ring slots. |
| REINFORCE | ANCHOR | Moves to the objective centre. |
| REINFORCE | RESERVE | Stages on an inner ring around the objective. |
| HOLD | GARRISON | Preserves the group's current assigned position. |

These are movement/tasking roles, not combat behavior scripts. SUPPORT does not order suppressive fire; RESERVE does not guarantee a safe rally point; geometric positions are not checked for cover, line of sight, slope, or road access. All waypoint commands remain server-local.


## Approach corridors and overwatch positions (1.6.0)

`rav_fnc_evaluateApproachRoute` samples three to six points along a straight line between the group's current position and a candidate destination. It scores water crossings, elevation change between samples, road exposure, and approximate visibility from up to three relevant hostile last-known tracks. The selected last-known coordinate is used only as an estimated observation origin; no live hostile unit position is read.

When the direct corridor score reaches the configured risk threshold, the task-position resolver evaluates two lateral endpoint alternatives using the existing terrain selector. The alternate must reduce the combined route/offset/terrain cost to be selected. This is a short local endpoint adjustment, not a detour path or navmesh solution. AI pathability remains an in-game validation requirement.

ATTACK/SUPPORT groups use `rav_fnc_selectOverwatchPosition`. It tests a preferred support location and six positions on a bounded arc between the objective and hostile last-known track. Each candidate is terrain-adjusted and scored using `checkVisibility`, nearby cover, slope, range to the track, distance from the preferred support location, and sampled approach risk. If no candidate exceeds the visibility threshold, RAV keeps the best terrain-adjusted fallback and records `NO_CLEAR_LAST_KNOWN_LINE_OF_SIGHT`.

The LOS check is only against a ground-height approximation of the last-known track. It is not proof of actual enemy occupancy, visibility through optics, ballistic clearance, suppression, or engagement capability. Cache sizes are limited to 256 route results and 128 overwatch results; route results expire after 45 seconds and overwatch results after 90 seconds.


## Coordinated attack movement (1.8.0)

RAV ATTACK posture now uses an objective-level movement phase manager. Roles are ranked and assigned before the movement phase is evaluated, ensuring that phase logic sees the complete ASSAULT/SUPPORT/RESERVE set.

| Phase | ASSAULT | SUPPORT | RESERVE | Exit condition |
|---|---|---|---|---|
| SUPPORT_DEPLOYMENT | Holds at its current position | Moves to its selected overwatch destination | Moves to its staging point | Support arrives at its assigned point, no usable support remains, or 300 seconds elapse |
| ASSAULT_ADVANCE | Advances toward the selected last-known track | Holds its overwatch point | Remains staged | Assault gets within 350 m of the track/arrives at its standoff task, no assault remains for 90 seconds, or 420 seconds elapse |
| RESERVE_COMMIT | Continues its task | Continues its task | Moves to staggered second-line positions behind the assault | Persists until posture changes or objective is deactivated |

SUPPORT readiness is based on reaching the assigned RAV position; it does not prove line of sight or enemy contact. The 300-second timeout prevents a dead or non-local support assignment from freezing an attack indefinitely. The 420-second assault timeout commits reserves as a fallback, not as a claim that the assault succeeded. Reserve targets are staggered laterally to avoid converging on the same waypoint.

ATTACK group-level and waypoint settings are role-aware. ASSAULT retains RED/FULL/LINE settings, SUPPORT uses AWARE/YELLOW/LIMITED/WEDGE, and RESERVE uses AWARE/YELLOW/NORMAL/WEDGE. The original group posture is still captured once and restored by the assignment release path.

The phase state is stored under `missionNamespace` variable `rav_attack_movement_states`, and the decision/operation records publish phase, support readiness, timeout, and reserve-commit fields. These are movement-coordination states only; RAV does not currently order actual suppressive fire, bounding overwatch, direct target assignments, or synchronized fire missions.

When no actionable hostile track meets the existing confidence threshold, support is not a phase gate: the attack movement phase releases ASSAULT immediately. During a temporary route-recovery detour, SUPPORT is not marked ready until the detour is complete and its actual overwatch target is restored. Role-specific waypoint metadata is checked by on-demand diagnostics and refreshed after locality returns.


## Combined-arms support assets (1.9.0)

RAV can register existing AI groups as ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, or GENERAL support assets. Registered assets are excluded from ordinary objective assignment and cannot also be registered as a reinforcement reserve or transport crew. Automatic support requests are generated from recent, side-scoped intelligence: ARMORED contacts request ANTI_ARMOR, AIR contacts request ANTI_AIR, and GROUND_VEHICLE contacts request ARMOR. Requests are only created if a compatible same-side asset is registered.

The support allocator chooses a compatible available asset using side, role compatibility, asset priority, request priority, and distance. It selects a terrain-adjusted staging position relative to the friendly objective and hostile last-known track, then evaluates a bounded sampled approach corridor. Support groups receive one uniquely tagged `RAV_HC_AI_COMBAT_SUPPORT` MOVE waypoint. Requests track QUEUED, DEPLOYING, ON_STATION, WAIT_LOCALITY, RELEASE_PENDING, and terminal states. Releasing a request removes only the tagged support waypoint and restores the group's original settings and saved current waypoint when locality permits.

This is support asset staging/tasking, not a complete weapon-control system. RAV does not order direct fire, assign targets to weapons, fire artillery, launch CAS, or fly aircraft. Registered assets must be mission placed and server local. Last-known intelligence coordinates are used; hostile live entity positions are not read by this system.
