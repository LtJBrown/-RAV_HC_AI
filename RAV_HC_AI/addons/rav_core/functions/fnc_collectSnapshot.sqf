/*
    Returns a small, read-only snapshot of server-visible AI groups.
    This function does not issue orders or transfer locality.
*/
if (!isServer) exitWith { createHashMap };

private _groups = allGroups select {
    !isNull _x &&
    { side _x in [west, east, resistance] } &&
    { { alive _x } count units _x > 0 }
};

private _snapshot = createHashMapFromArray [
    ["timestamp", diag_tickTime],
    ["groupCount", count _groups],
    ["groups", _groups apply {
        private _group = _x;
        createHashMapFromArray [
            ["group", _group],
            ["side", side _group],
            ["leader", leader _group],
            ["unitCount", { alive _x } count units _group],
            ["position", getPosATL (leader _group)],
            ["isLocal", local _group],
            ["combatMode", combatMode _group],
            ["behaviour", behaviour leader _group]
        ]
    }]
];

_snapshot
