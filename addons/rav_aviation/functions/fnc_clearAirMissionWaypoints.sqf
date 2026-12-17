/*
    Remove only waypoints tagged as RAV air-mission waypoints.
*/
params [["_group", grpNull, [grpNull]]];
if (isNull _group || {!local _group}) exitWith {false};
private _indexes = [];
{
    if ((waypointName [_group, _forEachIndex]) isEqualTo "RAV_AIR_MISSION") then {
        _indexes pushBack _forEachIndex;
    };
} forEach waypoints _group;
reverse _indexes;
{deleteWaypoint [_group, _x];} forEach _indexes;
true
