/*
    Produces a persistent operational picture for every active objective.

    Phases describe RAV's tasking state, not capture/ownership state:
      UNASSIGNED, DEPLOYING, CONSOLIDATING, ON_STATION, ATTACKING,
      CONTESTED, WAIT_LOCALITY.

    The function never changes the mission's objective owner or status.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_objectives", [], [[]]],
    ["_assessments", missionNamespace getVariable ["rav_objective_assessments", createHashMap], [createHashMap]],
    ["_decisions", missionNamespace getVariable ["rav_tactical_decisions", createHashMap], [createHashMap]]
];

private _now = diag_tickTime;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
private _activeIds = [];
private _changed = 0;

{
    private _objective = _x;
    private _objectiveId = _objective getOrDefault ["id", ""];
    if (_objectiveId isNotEqualTo "" && {(_objective getOrDefault ["status", "active"]) isEqualTo "active"}) then {
        _activeIds pushBack _objectiveId;
        private _assigned = 0;
        private _active = 0;
        private _arrived = 0;
        private _waiting = 0;
        private _roleCounts = createHashMap;

        {
            private _record = _assignments get _x;
            if ((_record getOrDefault ["objectiveId", ""]) isEqualTo _objectiveId) then {
                private _status = _record getOrDefault ["status", "UNKNOWN"];
                if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"]) then {
                    _assigned = _assigned + 1;
                    switch (_status) do {
                        case "ACTIVE": {_active = _active + 1};
                        case "ARRIVED": {_arrived = _arrived + 1};
                        case "WAIT_LOCALITY": {_waiting = _waiting + 1};
                    };
                    private _role = _record getOrDefault ["operationRole", "UNASSIGNED"];
                    _roleCounts set [_role, (_roleCounts getOrDefault [_role, 0]) + 1];
                };
            };
        } forEach (keys _assignments);

        private _assessment = _assessments getOrDefault [_objectiveId, createHashMap];
        private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
        private _threat = _assessment getOrDefault ["threatScore", 0];
        private _ratio = _assessment getOrDefault ["forceRatio", 99];
        private _posture = _decision getOrDefault ["posture", "HOLD"];
        private _phase = "UNASSIGNED";

        if (_threat >= 0.75 && {_ratio < 0.75}) then {
            _phase = "CONTESTED";
        } else {
            if (_waiting > 0 && {_active isEqualTo 0}) then {
                _phase = "WAIT_LOCALITY";
            } else {
                if (_posture isEqualTo "ATTACK" && {_assigned > 0}) then {
                    _phase = "ATTACKING";
                } else {
                    if (_assigned > 0 && {_arrived isEqualTo _assigned}) then {
                        _phase = "ON_STATION";
                    } else {
                        if (_arrived > 0 && {_active > 0}) then {
                            _phase = "CONSOLIDATING";
                        } else {
                            if (_active > 0 || {_waiting > 0}) then {
                                _phase = "DEPLOYING";
                            };
                        };
                    };
                };
            };
        };

        private _previous = _operations getOrDefault [_objectiveId, createHashMap];
        private _previousPhase = _previous getOrDefault ["phase", ""];
        private _phaseChangedAt = if (_phase isEqualTo _previousPhase) then {
            _previous getOrDefault ["phaseChangedAt", _now]
        } else {
            _changed = _changed + 1;
            _now
        };
        private _threatDelta = _threat - (_previous getOrDefault ["threatScore", _threat]);
        private _ratioDelta = _ratio - (_previous getOrDefault ["forceRatio", _ratio]);

        _operations set [_objectiveId, createHashMapFromArray [
            ["objectiveId", _objectiveId],
            ["side", _objective getOrDefault ["side", sideUnknown]],
            ["phase", _phase],
            ["previousPhase", _previousPhase],
            ["phaseChangedAt", _phaseChangedAt],
            ["phaseAge", _now - _phaseChangedAt],
            ["posture", _posture],
            ["reason", _decision getOrDefault ["reason", ""]],
            ["assignedGroups", _assigned],
            ["activeGroups", _active],
            ["arrivedGroups", _arrived],
            ["waitingLocalityGroups", _waiting],
            ["roleCounts", _roleCounts],
            ["threatScore", _threat],
            ["threatDelta", _threatDelta],
            ["forceRatio", _ratio],
            ["forceRatioDelta", _ratioDelta],
            ["attackTargetId", _assessment getOrDefault ["attackTargetId", ""]],
            ["attackTargetConfidence", _assessment getOrDefault ["attackTargetConfidence", 0]],
            ["attackMovementPhase", _decision getOrDefault ["movementPhase", "INACTIVE"]],
            ["supportReady", _decision getOrDefault ["supportReady", false]],
            ["supportRequired", _decision getOrDefault ["supportRequired", 0]],
            ["supportReadyCount", _decision getOrDefault ["supportReadyCount", 0]],
            ["reserveCommitted", _decision getOrDefault ["reserveCommitted", false]],
            ["movementPhaseReason", _decision getOrDefault ["movementPhaseReason", ""]],
            ["updatedAt", _now]
        ]];
    };
} forEach _objectives;

// Remove stale operational summaries after their objective is no longer active.
{
    if !(_x in _activeIds) then {_operations deleteAt _x};
} forEach (keys _operations);

missionNamespace setVariable ["rav_objective_operations", _operations];
createHashMapFromArray [
    ["objectivesTracked", count _operations],
    ["phaseChanges", _changed]
]
