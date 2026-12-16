/*
    Registers or replaces a commander objective.

    Example:
    [
        "OBJ_ALPHA",
        west,
        getMarkerPos "obj_alpha",
        75,
        2,
        10000
    ] call rav_fnc_registerObjective;

    Arguments:
      0: STRING - unique objective ID
      1: SIDE   - owning side
      2: ARRAY  - ATL position [x,y,z]
      3: NUMBER - priority, 0..100 (default 50)
      4: NUMBER - maximum groups assigned (default 2)
      5: NUMBER - maximum assignment distance in metres (default 10000)
      6: NUMBER - arrival/completion radius in metres (default 100)
      7: NUMBER - defensive ring radius in metres (default 150)

    Server only. Registration does not immediately issue orders.
*/
if (!isServer) exitWith { false };

params [
    ["_id", "", [""]],
    ["_side", sideUnknown, [west]],
    ["_position", [], [[]]],
    ["_priority", 50, [0]],
    ["_maxGroups", 2, [0]],
    ["_maxDistance", 10000, [0]],
    ["_completionRadius", 100, [0]],
    ["_defenseRadius", 150, [0]]
];

if (_id isEqualTo "") exitWith { false };
if !(_side in [west, east, resistance, civilian]) exitWith { false };
if (count _position < 2) exitWith { false };
if !((_position select 0) isEqualType 0 && {(_position select 1) isEqualType 0}) exitWith { false };
if (_maxGroups < 1 || {_maxDistance < 100} || {_completionRadius < 25} || {_completionRadius > 500} || {_defenseRadius < 50} || {_defenseRadius > 600}) exitWith { false };

_priority = (_priority max 0) min 100;
_maxGroups = floor _maxGroups;

private _objectives = missionNamespace getVariable ["rav_objectives", []];
_objectives = _objectives select { !((_x getOrDefault ["id", ""]) isEqualTo _id) };

private _objective = createHashMapFromArray [
    ["id", _id],
    ["side", _side],
    ["position", +_position],
    ["priority", _priority],
    ["maxGroups", _maxGroups],
    ["maxDistance", _maxDistance],
    ["completionRadius", _completionRadius],
    ["defenseRadius", _defenseRadius],
    ["status", "active"],
    ["updatedAt", diag_tickTime]
];

_objectives pushBack _objective;
missionNamespace setVariable ["rav_objectives", _objectives];

["Registered objective '%1' for %2.", [_id, _side]] call rav_fnc_log;
true
