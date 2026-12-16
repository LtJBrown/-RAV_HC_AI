/*
    Deletes only waypoints explicitly tagged as RAV objective waypoints.
    [_group, _waypointIndex, _expectedPosition] call rav_fnc_clearObjectiveWaypoint

    The index and expected position are retained in the function signature for
    compatibility with the lifecycle record, but the unique waypoint name is
    authoritative. This allows cleanup when another script moves the waypoint
    or changes the waypoint list and invalidates the stored index.
*/
if (!isServer) exitWith {false};
params [
    ["_group", grpNull],
    ["_waypointIndex", -1],
    ["_expectedPosition", []]
];

if (isNull _group || {!local _group}) exitWith {false};

private _ravWaypointIndices = [];
{
    private _candidateIndex = _x select 1;
    if ((waypointName [_group, _candidateIndex]) isEqualTo "RAV_HC_AI_OBJECTIVE") then {
        _ravWaypointIndices pushBack _candidateIndex;
    };
} forEach (waypoints _group);

// Delete from highest index down so earlier indices remain stable.
_ravWaypointIndices sort false;
{
    deleteWaypoint [_group, _x];
} forEach _ravWaypointIndices;

count _ravWaypointIndices > 0
