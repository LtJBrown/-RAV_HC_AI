/*
    Builds a side-by-side force summary from the read-only core snapshot.
    Returns a HashMap keyed by str side. Player groups are counted for
    situational awareness but are excluded from autonomous tasking later.
*/
if (!isServer) exitWith { createHashMap };

params [["_snapshot", createHashMap, [createHashMap]]];

private _assessment = createHashMap;
{
    private _sideKey = str (_x get "side");
    private _entry = _assessment getOrDefault [
        _sideKey,
        createHashMapFromArray [
            ["side", _x get "side"],
            ["groups", 0],
            ["units", 0],
            ["localGroups", 0],
            ["autonomousGroups", 0]
        ]
    ];

    private _group = _x get "group";
    private _aliveUnits = { alive _x } count units _group;
    _entry set ["groups", (_entry get "groups") + 1];
    _entry set ["units", (_entry get "units") + _aliveUnits];

    if (_x getOrDefault ["isLocal", false]) then {
        _entry set ["localGroups", (_entry get "localGroups") + 1];
    };

    if ({ isPlayer _x } count (units _group) isEqualTo 0) then {
        _entry set ["autonomousGroups", (_entry get "autonomousGroups") + 1];
    };

    _assessment set [_sideKey, _entry];
} forEach (_snapshot getOrDefault ["groups", []]);

_assessment
