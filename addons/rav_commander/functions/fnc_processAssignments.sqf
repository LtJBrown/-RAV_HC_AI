/*
    Verifies and maintains the objective-assignment lifecycle.

    Active records reserve objective capacity across commander cycles. Arrived
    groups remain assigned as objective garrisons. Invalid objectives, groups
    taken over by players, locality changes, and stalled movement are handled
    explicitly instead of silently creating duplicate tasking.

    Server only. Returns a HashMap of state-change counters.
*/
if (!isServer) exitWith {createHashMap};
params [["_objectives", [], [[]]]];

private _now = diag_tickTime;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _decisions = missionNamespace getVariable ["rav_tactical_decisions", createHashMap];
private _activeObjectives = createHashMap;
private _defenseSlotCounters = createHashMap;
private _stats = createHashMapFromArray [
    ["active", 0],
    ["arrived", 0],
    ["waitingLocality", 0],
    ["releasePending", 0],
    ["cancelPending", 0],
    ["waypointRecovered", 0],
    ["retried", 0],
    ["failed", 0],
    ["cancelled", 0],
    ["released", 0],
    ["expiredRecords", 0],
    ["movementMoving", 0],
    ["movementWaiting", 0],
    ["movementCombatPaused", 0],
    ["movementStalled", 0],
    ["movementProgressUpdates", 0],
    ["routeRecoverySuccess", 0],
    ["routeRecoveryFailed", 0]
];

{
    private _objective = _x;
    if ((_objective getOrDefault ["status", "active"]) isEqualTo "active") then {
        _activeObjectives set [_objective getOrDefault ["id", ""], _objective];
    };
} forEach _objectives;

{
    private _key = _x;
    private _record = _assignments get _key;
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    private _slotObjectiveId = _record getOrDefault ["objectiveId", ""];
    if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"]) then {
        private _slot = _record getOrDefault ["defenseSlot", -1];
        if !(_slot isEqualType 0 && {_slot >= 0}) then {
            _slot = _defenseSlotCounters getOrDefault [_slotObjectiveId, 0];
            _record set ["defenseSlot", _slot];
        };
        _defenseSlotCounters set [_slotObjectiveId, (_defenseSlotCounters getOrDefault [_slotObjectiveId, 0]) max (_slot + 1)];
    };
    private _group = _record getOrDefault ["group", grpNull];

    if (_status in ["FAILED", "CANCELLED", "RELEASED"]) then {
        if ((_now - (_record getOrDefault ["terminalAt", _now])) > 900) then {
            _assignments deleteAt _key;
            _stats set ["expiredRecords", (_stats get "expiredRecords") + 1];
        };
    } else {
        private _objectiveId = _record getOrDefault ["objectiveId", ""];
        private _objective = _activeObjectives getOrDefault [_objectiveId, createHashMap];
        private _waypointIndex = _record getOrDefault ["waypointIndex", -1];
        private _oldTarget = _record getOrDefault ["targetPosition", []];
        private _groupKey = _record getOrDefault ["groupKey", _key];

        if (isNull _group) then {
            _record set ["status", "FAILED"];
            _record set ["failureReason", "Assigned group no longer exists"];
            _record set ["terminalAt", _now];
            _record set ["retryAfter", _now + 300];
            _stats set ["failed", (_stats get "failed") + 1];
        } else {
            private _hasPlayers = {isPlayer _x} count units _group > 0;
            private _hasLivingUnits = {alive _x} count units _group > 0;

            if (_status in ["RELEASE_PENDING", "CANCEL_PENDING"] || {_hasPlayers} || {!_hasLivingUnits}) then {
                if (local _group) then {
                    [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                    [_group, "", true] call rav_fnc_applyTacticalPosture;
                    if ((_group getVariable ["rav_commander_group_key", ""]) isEqualTo _groupKey) then {
                        _group setVariable ["rav_commander_objective", ""];
                        _group setVariable ["rav_commander_waypoint", -1];
                        _group setVariable ["rav_commander_posture", nil];
                    };
                    if (_hasPlayers) then {
                        _record set ["status", "RELEASED"];
                        _record set ["releaseReason", "Player joined the assigned group"];
                        _record set ["terminalAt", _now];
                        _stats set ["released", (_stats get "released") + 1];
                    } else {
                        if (_status isEqualTo "CANCEL_PENDING") then {
                            _record set ["status", "CANCELLED"];
                            _record set ["terminalAt", _now];
                            _stats set ["cancelled", (_stats get "cancelled") + 1];
                        } else {
                            if (!_hasLivingUnits) then {
                                _record set ["status", "FAILED"];
                                _record set ["failureReason", "Assigned group has no living units"];
                                _record set ["terminalAt", _now];
                                _record set ["retryAfter", _now + 300];
                                _stats set ["failed", (_stats get "failed") + 1];
                            } else {
                                _record set ["status", "RELEASED"];
                                _record set ["terminalAt", _now];
                                _stats set ["released", (_stats get "released") + 1];
                            };
                        };
                    };
                } else {
                    if (_hasPlayers) then {
                        _record set ["status", "RELEASE_PENDING"];
                        _record set ["releaseReason", "Player joined; waiting for group locality before cleanup"];
                    } else {
                        if (_status isEqualTo "CANCEL_PENDING") then {
                            _record set ["status", "CANCEL_PENDING"];
                        } else {
                            _record set ["status", "RELEASE_PENDING"];
                        };
                    };
                };
            } else {
                if (count _objective isEqualTo 0 || {(_objective get "side") isNotEqualTo (_record getOrDefault ["side", sideUnknown])}) then {
                    if (local _group) then {
                        [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                        [_group, "", true] call rav_fnc_applyTacticalPosture;
                        _group setVariable ["rav_commander_objective", ""];
                        _group setVariable ["rav_commander_waypoint", -1];
                        _group setVariable ["rav_commander_posture", nil];
                        _record set ["status", "CANCELLED"];
                        _record set ["cancelReason", "Objective was removed, disabled, or changed side"];
                        _record set ["terminalAt", _now];
                        _stats set ["cancelled", (_stats get "cancelled") + 1];
                    } else {
                        _record set ["status", "CANCEL_PENDING"];
                    };
                } else {
                    if (!local _group) then {
                        _record set ["status", "WAIT_LOCALITY"];
                        _record set ["localityLostAt", _record getOrDefault ["localityLostAt", _now]];
                    } else {
                        if (_status isEqualTo "WAIT_LOCALITY") then {
                            _record set ["status", "ACTIVE"];
                            _record set ["lastProgressAt", _now];
                            _record set ["localityRestoredAt", _now];
                        };

                        private _objectivePosition = _objective get "position";
                        private _completionRadius = _objective getOrDefault ["completionRadius", 100];
                        private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
                        private _currentPosture = _record getOrDefault ["posture", "HOLD"];
                        private _desiredPosture = _decision getOrDefault ["posture", _currentPosture];
                        if (_desiredPosture in ["DEFEND", "REINFORCE", "ATTACK", "HOLD"] && {_desiredPosture isNotEqualTo _currentPosture}) then {
                            if ([_group, _desiredPosture, false, _record getOrDefault ["operationRole", ""]] call rav_fnc_applyTacticalPosture) then {
                                _record set ["posture", _desiredPosture];
                                _record set ["postureChangedAt", _now];
                                _group setVariable ["rav_commander_posture", _desiredPosture];
                            };
                        };

                        private _posture = _record getOrDefault ["posture", "HOLD"];
                        private _operationRole = _record getOrDefault ["operationRole", ""];
                        private _assaultHeldForSupport = _posture isEqualTo "ATTACK" && {_operationRole isEqualTo "ASSAULT"} && {(_decision getOrDefault ["movementPhase", "SUPPORT_DEPLOYMENT"]) isEqualTo "SUPPORT_DEPLOYMENT"};
                        private _desiredTaskPosition = if (_assaultHeldForSupport) then {
                            getPosATL (leader _group)
                        } else {
                            if (_posture isEqualTo "HOLD" && {count _oldTarget >= 2}) then {
                                +_oldTarget
                            } else {
                                [
                                    _objective,
                                    _posture,
                                    _record getOrDefault ["defenseSlot", 0],
                                    _decision,
                                    _operationRole,
                                    _record getOrDefault ["operationRank", 0],
                                    getPosATL (leader _group)
                                ] call rav_fnc_getObjectiveTaskPosition
                            }
                        };
                        if (count _desiredTaskPosition < 2) then {_desiredTaskPosition = +_objectivePosition};
                        private _postureChanged = _desiredPosture isNotEqualTo _currentPosture;
                        private _routeRecoveryActive = _record getOrDefault ["routeRecoveryActive", false];
                        if (_assaultHeldForSupport && {_routeRecoveryActive}) then {
                            _record set ["assaultHoldApplied", false];
                            _record set ["routeRecoveryActive", false];
                            _record deleteAt "routeRecoveryWaypoint";
                            _record deleteAt "routeRecoveryFinalTarget";
                            _record deleteAt "routeRecoveryStartedAt";
                            _routeRecoveryActive = false;
                        };
                        private _routeRecoveryReached = false;
                        if (_routeRecoveryActive) then {
                            private _recoveryWaypoint = _record getOrDefault ["routeRecoveryWaypoint", []];
                            private _recoveryFinalTarget = _record getOrDefault ["routeRecoveryFinalTarget", _desiredTaskPosition];
                            if (_postureChanged || {count _recoveryWaypoint < 2}) then {
                                // A new tactical posture supersedes a temporary route detour.
                                _record set ["routeRecoveryActive", false];
                                _record deleteAt "routeRecoveryWaypoint";
                                _record deleteAt "routeRecoveryFinalTarget";
                                _record deleteAt "routeRecoveryStartedAt";
                                _routeRecoveryActive = false;
                            } else {
                                if (((getPosATL (leader _group)) distance2D _recoveryWaypoint) <= (_completionRadius min 60)) then {
                                    // Reached the intermediate point. Restore the original tactical destination.
                                    _routeRecoveryReached = true;
                                    _oldTarget = +_recoveryWaypoint;
                                    _record set ["targetPosition", +_oldTarget];
                                    _desiredTaskPosition = +_recoveryFinalTarget;
                                    _record set ["routeRecoveryActive", false];
                                    _record deleteAt "routeRecoveryWaypoint";
                                    _record deleteAt "routeRecoveryFinalTarget";
                                    _record deleteAt "routeRecoveryStartedAt";
                                    _record set ["lastProgressAt", _now];
                                    _record set ["lastDistance", (getPosATL (leader _group)) distance2D _desiredTaskPosition];
                                    _record set ["lastPosition", getPosATL (leader _group)];
                                    _routeRecoveryActive = false;
                                } else {
                                    // Keep the intermediate point until it is reached; do not overwrite it
                                    // with the final objective target on every commander cycle.
                                    _desiredTaskPosition = +_recoveryWaypoint;
                                };
                            };
                        };
                        private _effectiveCompletionRadius = if (_routeRecoveryActive) then {_completionRadius min 60} else {_completionRadius};
                        private _storedObjectivePosition = _record getOrDefault ["objectivePosition", _objectivePosition];
                        private _objectiveMoved = _posture in ["DEFEND", "REINFORCE"] && {count _storedObjectivePosition >= 2} && {(_storedObjectivePosition distance2D _objectivePosition) > 150};
                        private _retargetReady = _postureChanged || {_now - (_record getOrDefault ["lastTacticalReplanAt", 0]) >= 120};
                        private _taskMoved = count _oldTarget >= 2 && {(_oldTarget distance2D _desiredTaskPosition) > 50} && {_retargetReady};
                        private _targetMoved = if (_routeRecoveryActive) then {false} else {_routeRecoveryReached || _objectiveMoved || _taskMoved || _postureChanged};

                        if (_targetMoved) then {
                            private _newIndex = [
                                _group,
                                _desiredTaskPosition,
                                _waypointIndex,
                                _oldTarget,
                                _completionRadius,
                                _posture,
                                _operationRole
                            ] call rav_fnc_issueObjectiveWaypoint;

                            if (_newIndex >= 0) then {
                                _record set ["targetPosition", +_desiredTaskPosition];
                                _record set ["objectivePosition", +_objectivePosition];
                                _record set ["attackTargetId", _decision getOrDefault ["attackTargetId", ""]];
                                _record set ["lastTacticalReplanAt", _now];
                                _record set ["waypointIndex", _newIndex];
                                _group setVariable ["rav_commander_waypoint", _newIndex];
                                _record set ["lastDistance", (getPosATL (leader _group)) distance2D _desiredTaskPosition];
                                _record set ["lastProgressAt", _now];
                                _record set ["lastPosition", getPosATL (leader _group)];
                                _record set ["status", "ACTIVE"];
                                _record set ["attempts", 1];
                                _record set ["routeRecoveryActive", false];
                                _record deleteAt "routeRecoveryWaypoint";
                                _record deleteAt "routeRecoveryFinalTarget";
                                _record deleteAt "routeRecoveryStartedAt";
                                _record set ["movementState", "TASK_UPDATED"];
                            } else {
                                [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                                [_group, "", true] call rav_fnc_applyTacticalPosture;
                                _group setVariable ["rav_commander_objective", ""];
                                _group setVariable ["rav_commander_waypoint", -1];
                                _group setVariable ["rav_commander_posture", nil];
                                _record set ["status", "FAILED"];
                                _record set ["failureReason", "Unable to update waypoint after objective or tactical target moved"];
                                _record set ["terminalAt", _now];
                                _record set ["retryAfter", _now + 300];
                                _stats set ["failed", (_stats get "failed") + 1];
                            };
                        } else {
                            _record set ["objectivePosition", +_objectivePosition];
                            private _targetPosition = if (count _oldTarget >= 2) then {+_oldTarget} else {+_desiredTaskPosition};
                            private _distance = (getPosATL (leader _group)) distance2D _targetPosition;
                            private _currentStatus = _record getOrDefault ["status", "ACTIVE"];
                            private _inCombat = (behaviour (leader _group)) isEqualTo "COMBAT";
                            private _hasRavWaypoint = false;
                            if (_currentStatus isNotEqualTo "ARRIVED" && {_distance > _effectiveCompletionRadius} && {!_inCombat}) then {
                                private _ravWaypoints = (waypoints _group) select {
                                    private _candidateIndex = _x select 1;
                                    (waypointName [_group, _candidateIndex]) isEqualTo "RAV_HC_AI_OBJECTIVE"
                                };
                                _hasRavWaypoint = count _ravWaypoints isEqualTo 1 &&
                                    {(waypointType [_group, (_ravWaypoints select 0) select 1]) isEqualTo "MOVE"} &&
                                    {count _oldTarget >= 2} &&
                                    {(waypointPosition [_group, (_ravWaypoints select 0) select 1]) distance2D _oldTarget <= 25};

                                // Mission scripts or other systems may remove/replace waypoints.
                                // Restore the RAV-owned task without consuming a stuck-route retry.
                                if (!_hasRavWaypoint) then {
                                    private _restoredIndex = [
                                        _group,
                                        _targetPosition,
                                        -1,
                                        [],
                                        _effectiveCompletionRadius,
                                        _posture,
                                        _operationRole
                                    ] call rav_fnc_issueObjectiveWaypoint;
                                    if (_restoredIndex >= 0) then {
                                        _record set ["waypointIndex", _restoredIndex];
                                        _record set ["lastProgressAt", _now];
                                        _record set ["lastDistance", _distance];
                                        _record set ["lastPosition", getPosATL (leader _group)];
                                        _record set ["status", "ACTIVE"];
                                        _group setVariable ["rav_commander_waypoint", _restoredIndex];
                                        _stats set ["waypointRecovered", (_stats get "waypointRecovered") + 1];
                                    } else {
                                        _record set ["status", "FAILED"];
                                        _record set ["failureReason", "RAV objective waypoint was missing and could not be restored"];
                                        _record set ["terminalAt", _now];
                                        _record set ["retryAfter", _now + 300];
                                        [_group, "", true] call rav_fnc_applyTacticalPosture;
                                        _group setVariable ["rav_commander_objective", ""];
                                        _group setVariable ["rav_commander_waypoint", -1];
                                        _group setVariable ["rav_commander_posture", nil];
                                        _stats set ["failed", (_stats get "failed") + 1];
                                    };
                                };
                            };

                            if ((_record getOrDefault ["status", "ACTIVE"]) isEqualTo "FAILED") then {
                                // Keep this assignment terminal for the cooldown period.
                            } else {
                                if (_distance <= _effectiveCompletionRadius) then {
                                [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                                _group setVariable ["rav_commander_waypoint", -1];
                                _record set ["status", "ARRIVED"];
                                _record set ["arrivedAt", _record getOrDefault ["arrivedAt", _now]];
                                _record set ["waypointIndex", -1];
                            } else {
                                if ((_record getOrDefault ["status", "ACTIVE"]) isEqualTo "ARRIVED") then {
                                    private _returnIndex = [
                                        _group,
                                        _targetPosition,
                                        -1,
                                        [],
                                        _effectiveCompletionRadius,
                                        _posture,
                                        _operationRole
                                    ] call rav_fnc_issueObjectiveWaypoint;
                                    if (_returnIndex >= 0) then {
                                        _record set ["status", "ACTIVE"];
                                        _record set ["waypointIndex", _returnIndex];
                                        _record set ["lastProgressAt", _now];
                                        _record set ["lastDistance", _distance];
                                        _record set ["attempts", 1];
                                        _group setVariable ["rav_commander_waypoint", _returnIndex];
                                    } else {
                                        [_group, "", true] call rav_fnc_applyTacticalPosture;
                                        _group setVariable ["rav_commander_objective", ""];
                                        _group setVariable ["rav_commander_waypoint", -1];
                                        _group setVariable ["rav_commander_posture", nil];
                                        _record set ["status", "FAILED"];
                                        _record set ["failureReason", "Unable to reassign group after it left an objective"];
                                        _record set ["terminalAt", _now];
                                        _record set ["retryAfter", _now + 300];
                                        _stats set ["failed", (_stats get "failed") + 1];
                                    };
                                };

                                if ((_record getOrDefault ["status", "ACTIVE"]) isEqualTo "FAILED") then {
                                    // Failed return-to-objective issuance stays terminal this cycle.
                                } else {
                                private _movement = [_group, _targetPosition, _record, _now] call rav_fnc_assessAssignmentMovement;
                                private _movementState = _movement getOrDefault ["state", "INVALID"];
                                private _movementPosition = _movement getOrDefault ["position", getPosATL (leader _group)];
                                private _movementDistance = _movement getOrDefault ["distance", _distance];
                                _record set ["movementState", _movementState];
                                _record set ["movementLastSampleAt", _now];
                                _record set ["movementLastDistance", _movementDistance];
                                _record set ["movementDisplacement", _movement getOrDefault ["displacement", 0]];
                                _record set ["movementTimeout", _movement getOrDefault ["timeout", 0]];

                                if (_movementState isEqualTo "COMBAT_PAUSE") then {
                                    if ((_record getOrDefault ["combatPauseStartedAt", -1]) < 0) then {
                                        _record set ["combatPauseStartedAt", _now];
                                    };
                                    _stats set ["movementCombatPaused", (_stats get "movementCombatPaused") + 1];
                                } else {
                                    private _combatPauseStarted = _record getOrDefault ["combatPauseStartedAt", -1];
                                    if (_combatPauseStarted >= 0) then {
                                        _record set ["combatPauseSeconds", (_record getOrDefault ["combatPauseSeconds", 0]) + (_now - _combatPauseStarted)];
                                        _record deleteAt "combatPauseStartedAt";
                                        // Give the group a fresh grace window after reacting to contact.
                                        _record set ["lastProgressAt", _now];
                                        _record set ["lastDistance", _movementDistance];
                                        _record set ["lastPosition", +_movementPosition];
                                        _record set ["movementState", "RESUMED_AFTER_COMBAT"];
                                        _stats set ["movementWaiting", (_stats get "movementWaiting") + 1];
                                    } else {
                                        if (_movement getOrDefault ["progress", false]) then {
                                            _record set ["lastProgressAt", _now];
                                            _record set ["lastDistance", _movementDistance];
                                            _record set ["lastPosition", +_movementPosition];
                                            _record set ["movementState", "MOVING"];
                                            _stats set ["movementMoving", (_stats get "movementMoving") + 1];
                                            _stats set ["movementProgressUpdates", (_stats get "movementProgressUpdates") + 1];
                                        } else {
                                            if (_movementState isEqualTo "STALLED") then {
                                                _stats set ["movementStalled", (_stats get "movementStalled") + 1];
                                                private _attempts = _record getOrDefault ["attempts", 1];
                                                private _recoveryAttempts = _record getOrDefault ["routeRecoveryAttempts", 0];
                                                private _recoveryIssued = false;

                                                if (!_routeRecoveryActive && {_recoveryAttempts < 1}) then {
                                                    private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
                                                    private _recovery = [
                                                        _movementPosition,
                                                        _targetPosition,
                                                        _record getOrDefault ["side", sideUnknown],
                                                        _record getOrDefault ["operationRole", "GARRISON"],
                                                        _contacts
                                                    ] call rav_fnc_planRouteRecovery;
                                                    if (_recovery getOrDefault ["valid", false]) then {
                                                        private _recoveryPosition = _recovery getOrDefault ["position", []];
                                                        private _recoveryIndex = [
                                                            _group,
                                                            _recoveryPosition,
                                                            _waypointIndex,
                                                            _oldTarget,
                                                            _completionRadius min 60,
                                                            _posture,
                                                            _operationRole
                                                        ] call rav_fnc_issueObjectiveWaypoint;
                                                        if (_recoveryIndex >= 0) then {
                                                            _record set ["targetPosition", +_recoveryPosition];
                                                            _record set ["routeRecoveryActive", true];
                                                            _record set ["routeRecoveryWaypoint", +_recoveryPosition];
                                                            _record set ["routeRecoveryFinalTarget", +_targetPosition];
                                                            _record set ["routeRecoveryStartedAt", _now];
                                                            _record set ["routeRecoveryAttempts", _recoveryAttempts + 1];
                                                            _record set ["waypointIndex", _recoveryIndex];
                                                            _record set ["lastProgressAt", _now];
                                                            _record set ["lastDistance", _movementPosition distance2D _recoveryPosition];
                                                            _record set ["lastPosition", +_movementPosition];
                                                            _record set ["movementState", "ROUTE_RECOVERY"];
                                                            _record set ["attempts", _attempts + 1];
                                                            _group setVariable ["rav_commander_waypoint", _recoveryIndex];
                                                            _stats set ["routeRecoverySuccess", (_stats get "routeRecoverySuccess") + 1];
                                                            _stats set ["retried", (_stats get "retried") + 1];
                                                            _recoveryIssued = true;
                                                        };
                                                    };
                                                    if (!_recoveryIssued) then {
                                                        _stats set ["routeRecoveryFailed", (_stats get "routeRecoveryFailed") + 1];
                                                    };
                                                };

                                                if (!_recoveryIssued) then {
                                                    if (_attempts < 3) then {
                                                        private _newIndex = [
                                                            _group,
                                                            _targetPosition,
                                                            _waypointIndex,
                                                            _oldTarget,
                                                            _effectiveCompletionRadius,
                                                            _posture,
                                                            _operationRole
                                                        ] call rav_fnc_issueObjectiveWaypoint;
                                                        if (_newIndex >= 0) then {
                                                            _record set ["waypointIndex", _newIndex];
                                                            _group setVariable ["rav_commander_waypoint", _newIndex];
                                                            _record set ["attempts", _attempts + 1];
                                                            _record set ["lastProgressAt", _now];
                                                            _record set ["lastDistance", _movementDistance];
                                                            _record set ["lastPosition", +_movementPosition];
                                                            _record set ["status", "ACTIVE"];
                                                            _record set ["movementState", "WAYPOINT_RETRY"];
                                                            _stats set ["retried", (_stats get "retried") + 1];
                                                        } else {
                                                            [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                                                            [_group, "", true] call rav_fnc_applyTacticalPosture;
                                                            _group setVariable ["rav_commander_objective", ""];
                                                            _group setVariable ["rav_commander_waypoint", -1];
                                                            _group setVariable ["rav_commander_posture", nil];
                                                            _record set ["status", "FAILED"];
                                                            _record set ["failureReason", "Unable to reissue stalled objective waypoint"];
                                                            _record set ["terminalAt", _now];
                                                            _record set ["retryAfter", _now + 300];
                                                            _stats set ["failed", (_stats get "failed") + 1];
                                                        };
                                                    } else {
                                                        [_group, _waypointIndex, _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                                                        [_group, "", true] call rav_fnc_applyTacticalPosture;
                                                        _group setVariable ["rav_commander_objective", ""];
                                                        _group setVariable ["rav_commander_waypoint", -1];
                                                        _group setVariable ["rav_commander_posture", nil];
                                                        _record set ["status", "FAILED"];
                                                        _record set ["failureReason", "Group made no route progress after route recovery and waypoint retries"];
                                                        _record set ["terminalAt", _now];
                                                        _record set ["retryAfter", _now + 300];
                                                        _stats set ["failed", (_stats get "failed") + 1];
                                                    };
                                                };
                                            } else {
                                                // Keep the last confirmed-progress baseline so small movements
                                                // accumulate instead of resetting on every scheduler cycle.
                                                _record set ["movementState", "WAITING"];
                                                _stats set ["movementWaiting", (_stats get "movementWaiting") + 1];
                                            };
                                        };
                                    };
                                };
                                };
                                };
                            };
                        };
                    };
                };
            };
        };

        private _finalStatus = _record getOrDefault ["status", "UNKNOWN"];
        if (_finalStatus isEqualTo "ACTIVE") then {_stats set ["active", (_stats get "active") + 1]};
        if (_finalStatus isEqualTo "ARRIVED") then {_stats set ["arrived", (_stats get "arrived") + 1]};
        if (_finalStatus isEqualTo "WAIT_LOCALITY") then {_stats set ["waitingLocality", (_stats get "waitingLocality") + 1]};
        if (_finalStatus isEqualTo "RELEASE_PENDING") then {_stats set ["releasePending", (_stats get "releasePending") + 1]};
        if (_finalStatus isEqualTo "CANCEL_PENDING") then {_stats set ["cancelPending", (_stats get "cancelPending") + 1]};
        _record set ["updatedAt", _now];
        _assignments set [_key, _record];
    };
} forEach (keys _assignments);

missionNamespace setVariable ["rav_commander_assignments", _assignments];
_stats
