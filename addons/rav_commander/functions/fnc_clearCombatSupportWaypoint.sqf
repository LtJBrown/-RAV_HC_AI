/*
    Deletes only waypoints tagged RAV_HC_AI_COMBAT_SUPPORT. When _restore is
    true, restores the group's recorded pre-support current waypoint if valid.

    [_group, _restore, _originalWaypointIndex] call rav_fnc_clearCombatSupportWaypoint
*/
if (!isServer) exitWith {false};
params [["_group", grpNull], ["_restore", true, [false]], ["_originalWaypoint", -1, [0]]];
if (isNull _group || {!local _group}) exitWith {false};
private _indices = [];
{
    private _index = _x select 1;
    if ((waypointName [_group, _index]) isEqualTo "RAV_HC_AI_COMBAT_SUPPORT") then {_indices pushBack _index};
} forEach (waypoints _group);
_indices sort false;
{deleteWaypoint [_group, _x]} forEach _indices;
if (_restore && {_originalWaypoint >= 0}) then {
    private _remaining = waypoints _group;
    if (_originalWaypoint < count _remaining) then {_group setCurrentWaypoint [_group, _originalWaypoint]};
};
count _indices > 0
