# RAV Commander Pipeline — Milestone 0.2

## What this milestone does

This is the first functional, deliberately limited commander loop:

1. Collects the server-visible group snapshot.
2. Builds a side-based force assessment.
3. Scores registered objectives by priority and distance.
4. Assigns server-local, AI-only groups within each objective's capacity/range.
5. Issues a `MOVE` waypoint for a changed assignment.

It does not yet perform enemy intelligence fusion, attack/defend task selection, transport coordination, reinforcement management, or High Command integration.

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
- RAV creates or replaces only the waypoint index it tracks on each group. Other mission waypoints are left alone.
- No `CfgRemoteExec` entry is added. Headless-client locality handoff is not implemented in this milestone.
- If a group migrates to a headless client, RAV skips it until locality support is implemented.

## Current limitations

- This is a basic objective movement allocator, not a complete tactical commander.
- Objective ownership and validity are supplied by the mission; RAV does not capture or validate objectives.
- Scoring currently uses priority minus distance penalty. Threat, supply, terrain, objective state, and force ratios are not yet included.
- The implementation has not been packaged with Addon Builder or tested in Arma 3. Validate on a disposable test mission before using it in a live operation.

## Suggested test

Create two opposing AI groups and two markers. Register one objective for each side. Confirm that only AI-only server-local groups receive a MOVE waypoint, player-containing groups remain untouched, and removing an objective prevents new assignments.
