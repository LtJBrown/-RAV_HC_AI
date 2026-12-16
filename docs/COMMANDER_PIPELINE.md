# RAV Commander Pipeline — Current Source: 1.4.0

## Current commander cycle

The current server-side commander cycle runs the following bounded pipeline:

1. Collects the server-visible group snapshot.
2. Builds a side-based force assessment.
3. Scores registered objectives by priority and distance.
4. Scores objectives using priority, threat urgency, distance, and remaining group capacity.
5. Retains active assignments across cycles so objective capacity is not reset and groups are not repeatedly retasked.
6. Issues a `MOVE` waypoint for a new assignment and records its lifecycle.
7. Verifies arrival, objective movement/removal, player takeover, locality changes, and stalled routes.
8. Retries a stalled route twice (unless the group is in COMBAT), then fails it with a five-minute same-objective cooldown.

The core loop also runs the registered reinforcement, ground transport, and logistics managers. These systems remain separate bounded modules; the tactical coordinator does not yet orchestrate artillery, aviation, fire support, or headless-client workloads.

## Registering objectives

Run objective registration on the server after mission initialization. Example:

```sqf
[
    "OBJ_ALPHA",
    west,
    getMarkerPos "obj_alpha",
    75,      // priority: 0-100
    2,       // maximum groups assigned
    10000    // maximum assignment distance in metres
] call rav_fnc_registerObjective;

[
    "OBJ_BRAVO",
    east,
    getMarkerPos "obj_bravo",
    60,
    3,
    8000
] call rav_fnc_registerObjective;
```

The position can be a marker position or an explicit ATL position array. Objective IDs must be unique. Registering an existing ID replaces its previous definition.

Remove an objective with:

```sqf
"OBJ_ALPHA" call rav_fnc_unregisterObjective;
```

## Safety and locality rules

- Only the server registers objectives and runs strategic planning.
- Only groups local to the server are considered for autonomous tasking.
- Groups containing player units are excluded from autonomous movement orders.
- RAV tracks its objective waypoint index and checks the RAV waypoint name, type, and position before deleting it. Other mission waypoints should be left alone; missions that insert/delete waypoints while RAV assignments are active still require runtime regression testing.
- No `CfgRemoteExec` entry is added. Headless-client locality handoff is not implemented in this milestone.
- If a group migrates to a headless client, RAV skips it until locality support is implemented.

## Current limitations

- Tactical doctrine and coordinated roles now drive bounded group movement and posture settings, but this is not a complete combined-arms commander.
- ATTACK elements use ASSAULT, SUPPORT, and RESERVE roles. SUPPORT and RESERVE destinations are geometric approximations, not terrain-aware fire support or manoeuvre orders.
- `rav_objective_operations` reports UNASSIGNED, DEPLOYING, CONSOLIDATING, ON_STATION, ATTACKING, CONTESTED, or WAIT_LOCALITY. These phases do not imply capture or ownership.
- Objective ownership and validity are supplied by the mission; RAV does not capture or validate objectives.
- Planning uses objective priority, tactical urgency, distance, assignment fill ratio, and posture-specific task positions. Terrain analysis, supply-aware planning, and a detailed combat-power model are not included.
- The implementation has not been packaged with Addon Builder or tested in Arma 3. Validate on a disposable test mission before using it in a live operation.

## Suggested test

Create two opposing AI groups and two markers. Register one objective for each side. Confirm that only AI-only server-local groups receive a MOVE waypoint, player-containing groups remain untouched, and removing an objective prevents new assignments.


## Assignment lifecycle API

The sixth objective argument remains maximum assignment distance. The seventh optional argument sets arrival radius (25–500 m, default 100 m). The eighth optional argument sets the defensive-ring radius (50–600 m, default 150 m). Existing six- and seven-argument mission calls remain compatible.

```sqf
["OBJ_ALPHA", west, getMarkerPos "obj_alpha", 75, 2, 10000, 125] call rav_fnc_registerObjective;
[group myAIUnit] call rav_fnc_releaseAssignment;
```

Run `[] call rav_fnc_runDiagnostics;` to review counts of active, arrived, locality-waiting, and failed objective assignments.

See `TACTICAL_DOCTRINE.md` for posture thresholds, defensive-ring geometry, retasking behavior, and limitations.


## Coordinated operation status (1.4.0)

The commander publishes a HashMap per active objective in `missionNamespace getVariable ["rav_objective_operations", createHashMap]`. Each record reports tasking phase, posture, assigned/active/arrived/locality-waiting groups, role counts, current threat, threat delta, force ratio, and force-ratio delta. Mission scripts may read these records for UI, briefings, or mission-specific logic. The records are telemetry only and do not authorize objective capture or mission completion.

The coordination pass runs after new assignments are issued. This allows new groups to be included in role ranking in the same commander cycle. Role changes may replace only the tagged RAV objective waypoint; unrelated mission waypoints are not intentionally removed.
