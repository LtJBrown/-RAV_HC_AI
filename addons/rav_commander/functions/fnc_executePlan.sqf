/*
    Commits new objective assignments and issues their first waypoint.
    Existing active assignments are never replaced by a fresh plan. Only the
    RAV-owned waypoint associated with a prior terminal record may be replaced.
*/
if (!isServer) exitWith {0};
params [["_plan", [], [[]]]];

private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _ordersIssued = 0;
private _now = diag_tickTime;

{
    private _assignment = _x;
    private _group = _assignment getOrDefault ["group", grpNull];
    private _groupKey = _assignment getOrDefault ["groupKey", ""];
    private _objectiveId = _assignment getOrDefault ["objectiveId", ""];
    private _targetPosition = _assignment getOrDefault ["position", []];
    private _side = _assignment getOrDefault ["side", sideUnknown];
    private _objectiveIndex = _objectives findIf {
        (_x getOrDefault ["id", ""]) isEqualTo _objectiveId &&
        {(_x getOrDefault ["side", sideUnknown]) isEqualTo _side} &&
        {(_x getOrDefault ["status", "active"]) isEqualTo "active"}
    };

    if (
        !isNull _group &&
        {_groupKey isNotEqualTo ""} &&
        {local _group} &&
        {side _group isEqualTo _side} &&
        {{alive _x} count units _group > 0} &&
        {{isPlayer _x} count units _group isEqualTo 0} &&
        {_objectiveIndex >= 0} &&
        {count _targetPosition >= 2}
    ) then {
        private _previous = _assignments getOrDefault [_groupKey, createHashMap];
        private _previousStatus = _previous getOrDefault ["status", ""];
        private _alreadyAssigned = _previousStatus in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"];
        private _retryBlocked = (_previous getOrDefault ["objectiveId", ""]) isEqualTo _objectiveId && {_now < (_previous getOrDefault ["retryAfter", 0])};

        if (!_alreadyAssigned && {!_retryBlocked}) then {
            private _oldIndex = _previous getOrDefault ["waypointIndex", -1];
            private _oldTarget = _previous getOrDefault ["targetPosition", []];
            private _completionRadius = _assignment getOrDefault ["completionRadius", 100];
            private _waypointIndex = [
                _group,
                _targetPosition,
                _oldIndex,
                _oldTarget,
                _completionRadius
            ] call rav_fnc_issueObjectiveWaypoint;

            if (_waypointIndex >= 0) then {
                private _distance = (getPosATL (leader _group)) distance2D _targetPosition;
                _group setVariable ["rav_commander_objective", _objectiveId];
                _group setVariable ["rav_commander_waypoint", _waypointIndex];

                _assignments set [_groupKey, createHashMapFromArray [
                    ["groupKey", _groupKey],
                    ["group", _group],
                    ["side", _side],
                    ["objectiveId", _objectiveId],
                    ["targetPosition", +_targetPosition],
                    ["status", "ACTIVE"],
                    ["posture", _assignment getOrDefault ["posture", "HOLD"]],
                    ["score", _assignment getOrDefault ["score", 0]],
                    ["waypointIndex", _waypointIndex],
                    ["completionRadius", _completionRadius],
                    ["createdAt", _now],
                    ["updatedAt", _now],
                    ["lastProgressAt", _now],
                    ["lastDistance", _distance],
                    ["lastPosition", getPosATL (leader _group)],
                    ["attempts", 1]
                ]];
                _ordersIssued = _ordersIssued + 1;
            };
        };
    };
} forEach _plan;

missionNamespace setVariable ["rav_commander_assignments", _assignments];
_ordersIssued
