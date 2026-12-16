/*
    Manually releases a group's current RAV objective task.
    Usage: [group _unit] call rav_fnc_releaseAssignment;
    If the group is not server-local, cleanup is deferred until locality returns.
*/
if (!isServer) exitWith {false};
params [["_group", grpNull]];
if (isNull _group) exitWith {false};

private _groupKey = [_group] call rav_fnc_getGroupKey;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _record = _assignments getOrDefault [_groupKey, createHashMap];
if (count _record isEqualTo 0) exitWith {false};

private _status = _record getOrDefault ["status", ""];
if !(_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING"]) exitWith {false};

_record set ["releaseReason", "Released by mission script"];
_record set ["updatedAt", diag_tickTime];
if (local _group) then {
    [_group, _record getOrDefault ["waypointIndex", -1], _record getOrDefault ["targetPosition", []]] call rav_fnc_clearObjectiveWaypoint;
    [_group, "", true] call rav_fnc_applyTacticalPosture;
    _group setVariable ["rav_commander_posture", nil];
    if ((_group getVariable ["rav_commander_group_key", ""]) isEqualTo _groupKey) then {
        _group setVariable ["rav_commander_objective", ""];
        _group setVariable ["rav_commander_waypoint", -1];
    };
    _record set ["status", "RELEASED"];
    _record set ["terminalAt", diag_tickTime];
} else {
    _record set ["status", "RELEASE_PENDING"];
};

_assignments set [_groupKey, _record];
missionNamespace setVariable ["rav_commander_assignments", _assignments];
true
