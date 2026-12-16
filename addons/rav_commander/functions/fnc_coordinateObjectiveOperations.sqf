/*
    Coordinates all assigned groups working the same objective.

    Roles by posture:
      ATTACK: ASSAULT (strongest), SUPPORT (second), RESERVE (remaining)
      DEFEND: SECURITY (first), DEFENDER (remaining)
      REINFORCE: ANCHOR (first), RESERVE (remaining)
      HOLD: GARRISON

    ATTACK movement is phased: SUPPORT deploys to overwatch first, ASSAULT is
    held until support is on station (or a timeout expires), then RESERVE commits
    after the assault reaches its target area or the assault phase times out.

    Role assignment is completed before movement tasking so phase evaluation
    sees a consistent set of roles. Only server-local AI-only groups are tasked.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_objectives", [], [[]]],
    ["_decisions", missionNamespace getVariable ["rav_tactical_decisions", createHashMap], [createHashMap]]
];

private _now = diag_tickTime;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _groupsByObjective = createHashMap;
private _stats = createHashMapFromArray [
    ["objectives", 0], ["groups", 0], ["roleChanges", 0],
    ["waypointsRetasked", 0], ["retaskFailures", 0],
    ["attackPhaseChanges", 0], ["supportWaitingObjectives", 0],
    ["assaultReleasedObjectives", 0], ["reserveCommittedObjectives", 0],
    ["supportTimeouts", 0]
];

{
    private _key = _x;
    private _record = _assignments get _key;
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    private _objectiveId = _record getOrDefault ["objectiveId", ""];
    if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"] && {_objectiveId isNotEqualTo ""}) then {
        private _keys = _groupsByObjective getOrDefault [_objectiveId, []];
        _keys pushBack _key;
        _groupsByObjective set [_objectiveId, _keys];
    };
} forEach (keys _assignments);

{
    private _objective = _x;
    private _objectiveId = _objective getOrDefault ["id", ""];
    if (_objectiveId isNotEqualTo "" && {(_objective getOrDefault ["status", "active"]) isEqualTo "active"}) then {
        private _assignmentKeys = _groupsByObjective getOrDefault [_objectiveId, []];
        private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
        private _posture = _decision getOrDefault ["posture", "HOLD"];

        if (count _assignmentKeys > 0) then {
            _stats set ["objectives", (_stats get "objectives") + 1];
            private _ranked = [];
            {
                private _key = _x;
                private _record = _assignments get _key;
                private _group = _record getOrDefault ["group", grpNull];
                private _strength = 0;
                if (!isNull _group) then {
                    _strength = {alive _x} count units _group;
                    if ({alive _x && {vehicle _x isNotEqualTo _x}} count units _group > 0) then {
                        _strength = _strength + 3;
                    };
                };
                _ranked pushBack [-_strength, _key];
            } forEach _assignmentKeys;
            _ranked sort true;

            // Pass 1: assign all roles before evaluating the attack movement phase.
            private _rank = 0;
            {
                private _key = _x select 1;
                private _record = _assignments get _key;
                private _group = _record getOrDefault ["group", grpNull];
                private _role = switch (_posture) do {
                    case "ATTACK": {
                        if (_rank isEqualTo 0) then {"ASSAULT"} else {
                            if (_rank isEqualTo 1) then {"SUPPORT"} else {"RESERVE"}
                        }
                    };
                    case "DEFEND": {if (_rank isEqualTo 0) then {"SECURITY"} else {"DEFENDER"}};
                    case "REINFORCE": {if (_rank isEqualTo 0) then {"ANCHOR"} else {"RESERVE"}};
                    default {"GARRISON"};
                };
                private _oldRole = _record getOrDefault ["operationRole", ""];
                private _roleChanged = _oldRole isNotEqualTo _role;
                if (_roleChanged) then {
                    _record set ["operationRole", _role];
                    _record set ["operationRoleChangedAt", _now];
                    _record set ["operationRoleChanged", true];
                    _record deleteAt "attackSupportTargetIssued";
                    _record deleteAt "attackSupportTargetId";
                    _stats set ["roleChanges", (_stats get "roleChanges") + 1];
                } else {
                    _record set ["operationRoleChanged", false];
                };
                _record set ["operationRank", _rank];
                _record set ["operationPosture", _posture];
                _record set ["operationUpdatedAt", _now];
                _assignments set [_key, _record];
                _rank = _rank + 1;
            } forEach _ranked;

            missionNamespace setVariable ["rav_commander_assignments", _assignments];
            private _movementUpdate = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
            _decision = _movementUpdate getOrDefault ["decision", _decision];
            _decisions set [_objectiveId, _decision];
            if (_movementUpdate getOrDefault ["phaseChanged", false]) then {
                _stats set ["attackPhaseChanges", (_stats get "attackPhaseChanges") + 1];
            };
            if ((_movementUpdate getOrDefault ["phase", ""]) isEqualTo "SUPPORT_DEPLOYMENT") then {
                _stats set ["supportWaitingObjectives", (_stats get "supportWaitingObjectives") + 1];
            };
            if (_movementUpdate getOrDefault ["assaultReleased", false]) then {
                _stats set ["assaultReleasedObjectives", (_stats get "assaultReleasedObjectives") + 1];
            };
            if (_movementUpdate getOrDefault ["reserveCommitted", false]) then {
                _stats set ["reserveCommittedObjectives", (_stats get "reserveCommittedObjectives") + 1];
            };
            if (_movementUpdate getOrDefault ["supportTimedOut", false]) then {
                _stats set ["supportTimeouts", (_stats get "supportTimeouts") + 1];
            };

            // Pass 2: issue/revise each role's destination using the shared phase.
            {
                private _key = _x select 1;
                private _record = _assignments get _key;
                private _group = _record getOrDefault ["group", grpNull];
                private _status = _record getOrDefault ["status", "UNKNOWN"];
                private _role = _record getOrDefault ["operationRole", "GARRISON"];

                if (!isNull _group && {local _group} && {_status in ["ACTIVE", "ARRIVED"]} && {{alive _x} count units _group > 0} && {{isPlayer _x} count units _group isEqualTo 0}) then {
                    // Apply role-aware group movement/combat settings after role ranking.
                    [_group, _posture, false, _role] call rav_fnc_applyTacticalPosture;

                    private _oldTarget = _record getOrDefault ["targetPosition", []];
                    private _routeRecoveryActive = _record getOrDefault ["routeRecoveryActive", false];
                    private _assaultHeld = _posture isEqualTo "ATTACK" && {_role isEqualTo "ASSAULT"} && {(_decision getOrDefault ["movementPhase", "SUPPORT_DEPLOYMENT"]) isEqualTo "SUPPORT_DEPLOYMENT"};
                    private _assaultHoldChanged = _assaultHeld isNotEqualTo (_record getOrDefault ["assaultHoldApplied", false]);
                    private _reserveCommitted = _posture isEqualTo "ATTACK" && {_role isEqualTo "RESERVE"} && {_decision getOrDefault ["reserveCommitted", false]};
                    private _reserveCommitChanged = _role isEqualTo "RESERVE" && {_reserveCommitted isNotEqualTo (_record getOrDefault ["reserveCommitApplied", false])};
                    private _movementTargetKey = _decision getOrDefault ["movementTargetKey", ""];
                    private _supportTargetChanged = _posture isEqualTo "ATTACK" && {_role isEqualTo "SUPPORT"} && {_movementTargetKey isNotEqualTo (_record getOrDefault ["attackSupportTargetId", ""])};
                    private _waypointRoleChanged = (_record getOrDefault ["waypointOperationRole", ""]) isNotEqualTo _role;
                    private _newTarget = if (_routeRecoveryActive) then {
                        +(_record getOrDefault ["routeRecoveryWaypoint", _oldTarget])
                    } else {
                        if (_assaultHeld) then {
                            getPosATL (leader _group)
                        } else {
                            if (_posture isEqualTo "HOLD" && {count _oldTarget >= 2}) then {
                                +_oldTarget
                            } else {
                                [
                                    _objective,
                                    _posture,
                                    _record getOrDefault ["defenseSlot", _rank],
                                    _decision,
                                    _role,
                                    _record getOrDefault ["operationRank", _rank],
                                    getPosATL (leader _group)
                                ] call rav_fnc_getObjectiveTaskPosition
                            }
                        }
                    };

                    private _targetMoved = count _newTarget >= 2 && {count _oldTarget >= 2} && {(_oldTarget distance2D _newTarget) > 75};
                    private _needsTarget = count _oldTarget < 2 && {count _newTarget >= 2};
                    private _roleChanged = _record getOrDefault ["operationRoleChanged", false];
                    private _forceRefresh = _roleChanged || {_waypointRoleChanged} || {_assaultHoldChanged} || {_reserveCommitChanged} || {_supportTargetChanged};
                    private _lastRetask = _record getOrDefault ["lastOperationRetaskAt", 0];
                    private _debounce = if (_posture isEqualTo "ATTACK") then {120} else {30};
                    private _retaskAllowed = _forceRefresh || {_now - _lastRetask >= _debounce};

                    if ((_targetMoved || _needsTarget || (_forceRefresh && {count _newTarget >= 2})) && {_retaskAllowed}) then {
                        private _completionRadius = _record getOrDefault ["completionRadius", _objective getOrDefault ["completionRadius", 100]];
                        private _effectiveCompletionRadius = if (_routeRecoveryActive) then {_completionRadius min 60} else {_completionRadius};
                        private _distance = (getPosATL (leader _group)) distance2D _newTarget;
                        if (_distance <= _effectiveCompletionRadius) then {
                            [_group, _record getOrDefault ["waypointIndex", -1], _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                            _record set ["status", "ARRIVED"];
                            _record set ["targetPosition", +_newTarget];
                            _record set ["lastDistance", _distance];
                            _record set ["arrivedAt", _record getOrDefault ["arrivedAt", _now]];
                            _record set ["waypointIndex", -1];
                            _group setVariable ["rav_commander_waypoint", -1];
                            _record set ["assaultHoldApplied", _assaultHeld];
                            _record set ["reserveCommitApplied", _reserveCommitted];
                            _record set ["operationRoleChanged", false];
                            _record set ["waypointOperationRole", _role];
                            if (_role isEqualTo "SUPPORT" && {_posture isEqualTo "ATTACK"}) then {
                                _record set ["attackSupportTargetIssued", true];
                                _record set ["attackSupportTargetId", _movementTargetKey];
                            };
                        } else {
                            private _newIndex = [
                                _group,
                                _newTarget,
                                _record getOrDefault ["waypointIndex", -1],
                                _oldTarget,
                                _completionRadius,
                                _posture,
                                _role
                            ] call rav_fnc_issueObjectiveWaypoint;
                            if (_newIndex >= 0) then {
                                _record set ["targetPosition", +_newTarget];
                                _record set ["waypointIndex", _newIndex];
                                _record set ["lastDistance", _distance];
                                _record set ["lastPosition", getPosATL (leader _group)];
                                _record set ["lastProgressAt", _now];
                                _record set ["lastOperationRetaskAt", _now];
                                _record set ["status", "ACTIVE"];
                                _group setVariable ["rav_commander_waypoint", _newIndex];
                                _record set ["assaultHoldApplied", _assaultHeld];
                                _record set ["reserveCommitApplied", _reserveCommitted];
                                _record set ["operationRoleChanged", false];
                                _record set ["waypointOperationRole", _role];
                                if (_role isEqualTo "SUPPORT" && {_posture isEqualTo "ATTACK"}) then {
                                    _record set ["attackSupportTargetIssued", true];
                                    _record set ["attackSupportTargetId", _movementTargetKey];
                                };
                                _stats set ["waypointsRetasked", (_stats get "waypointsRetasked") + 1];
                            } else {
                                _stats set ["retaskFailures", (_stats get "retaskFailures") + 1];
                                _record set ["operationRetaskFailureAt", _now];
                            };
                        };
                    };

                    if (_posture isEqualTo "ATTACK" && {_role isEqualTo "SUPPORT"} && {count _newTarget >= 2}) then {
                        _record set ["attackSupportTargetIssued", true];
                        _record set ["attackSupportTargetSetAt", _record getOrDefault ["attackSupportTargetSetAt", _now]];
                    } else {
                        if (_role isNotEqualTo "SUPPORT" || {_posture isNotEqualTo "ATTACK"}) then {
                            _record deleteAt "attackSupportTargetIssued";
                            _record deleteAt "attackSupportTargetId";
                            _record deleteAt "attackSupportTargetSetAt";
                        };
                    };
                };

                _assignments set [_key, _record];
                _stats set ["groups", (_stats get "groups") + 1];
            } forEach _ranked;
        } else {
            // No current assignments: still clear stale movement state for non-attack decisions.
            private _movementUpdate = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
            _decisions set [_objectiveId, _movementUpdate getOrDefault ["decision", _decision]];
            if (_movementUpdate getOrDefault ["phaseChanged", false]) then {
                _stats set ["attackPhaseChanges", (_stats get "attackPhaseChanges") + 1];
            };
        };
    };
} forEach _objectives;

missionNamespace setVariable ["rav_commander_assignments", _assignments];
missionNamespace setVariable ["rav_tactical_decisions", _decisions];
private _activeObjectiveIds = _objectives select {(_x getOrDefault ["status", "active"]) isEqualTo "active"} apply {_x getOrDefault ["id", ""]};
private _attackStates = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _staleAttackStates = 0;
{
    if !(_x in _activeObjectiveIds) then {
        _attackStates deleteAt _x;
        _staleAttackStates = _staleAttackStates + 1;
    };
} forEach (keys _attackStates);
missionNamespace setVariable ["rav_attack_movement_states", _attackStates];
_stats set ["staleAttackStatesCleared", _staleAttackStates];
_stats
