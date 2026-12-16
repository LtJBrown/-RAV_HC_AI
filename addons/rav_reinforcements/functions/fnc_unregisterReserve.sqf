/*
    Remove a reserve registration without deleting its group.
    [_id] call rav_fnc_unregisterReserve;
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
if (_id isEqualTo "") exitWith {false};
private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _record = _reserves getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0) exitWith {false};
private _group = _record getOrDefault ["group", grpNull];
if (!isNull _group) then {
    if (local _group) then {
        private _wpIndex = _group getVariable ["rav_reinforcement_waypoint", -1];
        if (_wpIndex >= 0 && {_wpIndex < count (waypoints _group)}) then {
            deleteWaypoint [_group, _wpIndex];
        };
        _group setVariable ["rav_reinforcement_waypoint", -1, true];
    };
    _group setVariable ["rav_is_reserve", false, true];
    _group setVariable ["rav_reserve_id", "", true];
    _group setVariable ["rav_reserve_status", "", true];
};
_reserves deleteAt _id;
missionNamespace setVariable ["rav_reinforcement_reserves", _reserves];
true
