# Objective assignment lifecycle — 1.2.1

## What changed

The earlier planner selected groups and issued MOVE waypoints, but did not maintain a persistent task record. That meant objective capacity was recalculated from zero on each cycle, active assignments could be effectively forgotten, and no standard recovery path existed for stalled routes or objectives that were removed.

Milestone 1.2 adds a missionNamespace HashMap named `rav_commander_assignments`. Each record is keyed by a stable group key created by `rav_fnc_getGroupKey`. The group key is stored on the group and does not depend on the group's display name or current leader.

## State model

| State | Meaning | Reserves objective capacity? |
|---|---|---:|
| `ACTIVE` | Group has an active RAV objective waypoint. | Yes |
| `ARRIVED` | Group is within the objective's arrival radius and remains assigned as a garrison. | Yes |
| `WAIT_LOCALITY` | Group is no longer server-local; RAV pauses commands and waits for server locality to return. | Yes |
| `RELEASE_PENDING` | Release requested, but waypoint cleanup is waiting for server locality. | Yes until cleanup |
| `CANCEL_PENDING` | Objective was invalidated while the group was non-local; cleanup is deferred. | Yes until cleanup |
| `FAILED` | Group/task became invalid or exhausted route retries. | No |
| `CANCELLED` | Objective was removed, disabled, or changed side. | No |
| `RELEASED` | Mission author or player takeover released the assignment. | No |

Terminal records are retained for 15 minutes for diagnostics/history, then pruned. A failed group/objective pair has a five-minute retry cooldown.

## Planning and execution

The planner counts retained assignments before considering new groups. It does not issue a second assignment to groups with ACTIVE, ARRIVED, WAIT_LOCALITY, RELEASE_PENDING, or CANCEL_PENDING records. New assignments are chosen using objective priority, tactical urgency, distance, and capacity fill ratio.

Each created waypoint is named `RAV_HC_AI_OBJECTIVE`. Cleanup uses the reserved RAV waypoint name as its identity, rather than trusting the stored index, waypoint type, or old target position. This allows cleanup after waypoint indices shift or another script moves or changes the RAV waypoint, while leaving unrelated mission waypoints untouched. The lifecycle restores a missing tagged waypoint without consuming a stuck-route retry. Mission-side waypoint editing still requires runtime testing.

## Progress and recovery

- Arrival radius is configurable per objective; default is 100 m and allowed range is 25–500 m.
- If an objective is re-registered more than 150 m from its previous position, the tracked RAV waypoint is updated. Smaller changes retain the existing route until the group reaches it or normal progress recovery is needed.
- If another script deletes the tagged RAV waypoint while the assignment is active, RAV restores it and resets the progress timer without consuming a route retry. Restoration is deferred while the group is in `COMBAT` so it does not override combat behavior.
- If an arrived group leaves its radius, it is tasked back to the objective.
- If no meaningful distance progress occurs for 240 seconds, RAV retries the route.
- A group in `COMBAT` does not accumulate stuck time.
- Two waypoint retries are allowed. If the route still makes no progress, the assignment becomes FAILED and receives a 300-second cooldown before the same objective can be assigned again.
- Group loss, player takeover, objective removal, or objective side change are handled as terminal state transitions.
- A non-server-local group is never remote-commanded. It enters WAIT_LOCALITY and resumes when server locality returns. HC handoff is not implemented.

## Mission API

Register an objective with the original six arguments, then optionally specify arrival radius and defensive-ring radius:

```sqf
["OBJ_ALPHA", west, getMarkerPos "obj_alpha", 75, 2, 10000, 125, 200] call rav_fnc_registerObjective;
```

The seventh argument is the 25–500 m arrival radius (default 100 m); the eighth is the 50–600 m defensive-ring radius (default 150 m). Existing six-argument registrations remain compatible. See `TACTICAL_DOCTRINE.md` for how each posture affects task positions.

Release one group's assignment:

```sqf
[group myAIUnit] call rav_fnc_releaseAssignment;
```

Release does not unregister the objective. If the group is not server-local, its RAV waypoint cleanup is deferred until locality returns.

Inspect assignment counts and integrity warnings:

```sqf
private _diagnostics = [] call rav_fnc_runDiagnostics;
private _counts = _diagnostics get "counts";
```

## Important limits

This is assignment lifecycle management, not route finding. Arma AI pathing can fail for terrain, buildings, water, combat, vehicle limitations, or mod-specific behavior. The progress thresholds are deliberately conservative and need in-game calibration. WAIT_LOCALITY prevents unsafe remote issuing but does not provide HC ownership transfer.
