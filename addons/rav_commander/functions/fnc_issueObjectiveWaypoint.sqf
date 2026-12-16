/*
    Creates one RAV-owned objective waypoint for a server-local AI-only group.
    All existing waypoints with RAV's reserved name are removed first, even if
    their stored index/position has become stale. Unrelated mission waypoints
    are never deleted.

    Returns the new waypoint index, or -1 when the group cannot be commanded.
*/
if (!isServer) exitWith {-1};
params [
    ["_group", grpNull],
    ["_targetPosition", []],
    ["_oldWaypointIndex", -1],
    ["_oldTargetPosition", []],
    ["_completionRadius", 100],
    ["_posture", "HOLD", [""]],
    ["_operationRole", "", [""]]
];

if (
    isNull _group ||
    {!local _group} ||
    {count _targetPosition < 2} ||
    {!((_targetPosition select 0) isEqualType 0 && {(_targetPosition select 1) isEqualType 0})} ||
    {{alive _x} count units _group isEqualTo 0} ||
    {{isPlayer _x} count units _group > 0}
) exitWith {-1};

// Function is deliberately idempotent: there can only be one RAV-owned MOVE task.
[_group, _oldWaypointIndex, _oldTargetPosition] call rav_fnc_clearObjectiveWaypoint;

private _waypoint = _group addWaypoint [_targetPosition, 0, -1, "RAV_HC_AI_OBJECTIVE"];
_waypoint setWaypointType "MOVE";
_waypoint setWaypointCompletionRadius (_completionRadius max 25);
private _settings = if (_posture isEqualTo "ATTACK") then {
    switch (_operationRole) do {
        case "SUPPORT": { ["AWARE", "YELLOW", "LIMITED"] };
        case "RESERVE": { ["AWARE", "YELLOW", "NORMAL"] };
        default { ["AWARE", "RED", "FULL"] };
    }
} else {
    switch (_posture) do {
        case "DEFEND": { ["AWARE", "YELLOW", "LIMITED"] };
        case "REINFORCE": { ["AWARE", "YELLOW", "NORMAL"] };
        default { ["AWARE", "YELLOW", "LIMITED"] };
    }
};
_waypoint setWaypointBehaviour (_settings select 0);
_waypoint setWaypointCombatMode (_settings select 1);
_waypoint setWaypointSpeed (_settings select 2);
_group setCurrentWaypoint _waypoint;
_waypoint select 1
