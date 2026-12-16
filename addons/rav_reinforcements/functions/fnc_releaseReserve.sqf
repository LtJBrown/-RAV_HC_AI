/*
    Return a deployed reserve to AVAILABLE. Does not teleport it.
    [_reserveId] call rav_fnc_releaseReserve;
*/
if (!isServer) exitWith {false};
params [["_reserveId", "", [""]]];
if (_reserveId isEqualTo "") exitWith {false};
private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _record = _reserves getOrDefault [_reserveId, createHashMap];
if (count _record isEqualTo 0) exitWith {false};
private _group = _record getOrDefault ["group", grpNull];
if (isNull _group || {!local _group}) exitWith {false};

private _wpIndex = _group getVariable ["rav_reinforcement_waypoint", -1];
if (_wpIndex >= 0 && {_wpIndex < count (waypoints _group)}) then {
    deleteWaypoint [_group, _wpIndex];
};
_group setVariable ["rav_reinforcement_waypoint", -1, true];
_group setVariable ["rav_reserve_status", "AVAILABLE", true];
_record set ["status", "AVAILABLE"];
_record set ["requestId", ""];
_record set ["objectiveId", ""];
_reserves set [_reserveId, _record];
missionNamespace setVariable ["rav_reinforcement_reserves", _reserves];
true
