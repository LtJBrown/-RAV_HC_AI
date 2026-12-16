# Reinforcement management API

RAV manages existing reserve groups. It does not spawn units or teleport them.

## Register reserves

Call on the server after the groups exist:

```sqf
["WEST_RESERVE_1", westReserveGroup, west, "INFANTRY", 70]
    call rav_fnc_registerReserve;

["WEST_ARMOR_1", westArmorReserve, west, "ARMOR", 90]
    call rav_fnc_registerReserve;
```

Roles are mission-defined strings. `GENERAL` can satisfy any requested role.
Registered reserve groups are excluded from normal RAV objective assignment.

## Request reinforcements

```sqf
[
    "REQ_ALPHA_DEFENSE",
    "OBJ_ALPHA",
    west,
    90,
    "INFANTRY",
    2,
    900
] call rav_fnc_requestReinforcements;
```

Arguments are request ID, objective ID, side, priority, required role, group count, and lifetime in seconds. The commander processes requests each strategic cycle. Requests may remain PARTIAL if not enough reserves are available.

## Release or unregister

```sqf
["WEST_RESERVE_1"] call rav_fnc_releaseReserve;
["WEST_RESERVE_1"] call rav_fnc_unregisterReserve;
```

Release returns a deployed reserve to AVAILABLE state. Unregister removes RAV management without deleting the group. Use release only when mission logic determines the group can return to the reserve pool.

## Request states

- `OPEN`: waiting for eligible reserves.
- `PARTIAL`: some groups dispatched, more requested.
- `FULFILLED`: requested number dispatched.
- `EXPIRED`: request lifetime elapsed.
- `INVALID_OBJECTIVE`: objective is missing, inactive, or belongs to another side.

## Limitations

- Requests are explicit; DEFEND/REINFORCE recommendations do not automatically move reserve groups.
- A dispatched group receives a MOVE waypoint and is marked DEPLOYED.
- Only server-local AI-only groups can be registered and dispatched.
- No automatic spawning, casualty replacement, HC locality handoff, or return-to-base logic is implemented.
