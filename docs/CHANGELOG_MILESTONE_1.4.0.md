# Milestone 1.4.0 — Coordinated Objective Operations

## New coordinated command layer
- Added `rav_fnc_coordinateObjectiveOperations` to group assignments by objective and assign deterministic operational roles.
- ATTACK assigns ASSAULT to the strongest eligible group, SUPPORT to the second, and RESERVE to remaining groups.
- DEFEND assigns SECURITY and DEFENDER roles.
- REINFORCE assigns ANCHOR and RESERVE roles.
- HOLD assigns GARRISON to all assigned groups.
- Mounted groups receive a small capability-ranking bonus; ranking uses stable group keys as the tie-breaker.

## Role-specific task destinations
- ASSAULT groups move toward the selected confidence-weighted hostile last-known track.
- SUPPORT groups receive a lateral support position distinct from the assault destination when terrain permits.
- ATTACK RESERVE groups receive staggered lateral staging positions between the objective and hostile track rather than stacking on one waypoint.
- REINFORCE RESERVE groups stage around the objective on an inner ring.
- Existing DEFEND ring positions remain distinct and are coordinated by assignment slot.
- Role changes can retask active and arrived assignments through RAV-owned waypoints; only server-local AI groups are commanded. HOLD preserves existing group positions rather than pulling all elements back to the objective centre.

## Objective operational picture
- Added `rav_fnc_updateObjectiveOperations` and persistent `rav_objective_operations` records.
- Added UNASSIGNED, DEPLOYING, CONSOLIDATING, ON_STATION, ATTACKING, CONTESTED, and WAIT_LOCALITY phases.
- Tracks assigned, active, arrived, and locality-waiting groups; role counts; posture; attack track confidence; threat changes; and force-ratio changes.
- Operation phases are tasking telemetry only. They do not alter mission objective ownership or capture state.

## Integration and validation assets
- Integrated coordination and operation updates into the commander cycle.
- Added role/phase telemetry to core state and RPT logging.
- Extended diagnostics for invalid roles and operation records.
- Added `tests/coordinated_operations_smoke.sqf` and expanded the dedicated-server regression plan.
- Updated README, architecture, and roadmap.

## Known limitations
- Support, reserve, and defensive positions use geometric offsets, not terrain/path suitability sampling.
- SUPPORT is a separate movement task, not suppressive fire or a fire-support command.
- No artillery, CAS, aviation, or combined-arms execution is added in this milestone.
- Source/static validation does not replace Addon Builder compilation or Arma multiplayer runtime tests.
