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
    ["expiredRecords", 0]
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
                            if ([_group, _desiredPosture] call rav_fnc_applyTacticalPosture) then {
                                _record set ["posture", _desiredPosture];
                                _record set ["postureChangedAt", _now];
                                _group setVariable ["rav_commander_posture", _desiredPosture];
                            };
                        };

                        private _posture = _record getOrDefault ["posture", "HOLD"];
                        private _desiredTaskPosition = if (_posture isEqualTo "HOLD" && {count _oldTarget >= 2}) then {
                            +_oldTarget
                        } else {
                            [
                                _objective,
                                _posture,
                                _record getOrDefault ["defenseSlot", 0],
                                _decision,
                                _record getOrDefault ["operationRole", ""],
                                _record getOrDefault ["operationRank", 0],
                                getPosATL (leader _group)
                            ] call rav_fnc_getObjectiveTaskPosition
                        };
                        if (count _desiredTaskPosition < 2) then {_desiredTaskPosition = +_objectivePosition};
                        private _storedObjectivePosition = _record getOrDefault ["objectivePosition", _objectivePosition];
                        private _objectiveMoved = _posture in ["DEFEND", "REINFORCE"] && {count _storedObjectivePosition >= 2} && {(_storedObjectivePosition distance2D _objectivePosition) > 150};
                        private _postureChanged = _desiredPosture isNotEqualTo _currentPosture;
                        private _retargetReady = _postureChanged || {_now - (_record getOrDefault ["lastTacticalReplanAt", 0]) >= 120};
                        private _taskMoved = count _oldTarget >= 2 && {(_oldTarget distance2D _desiredTaskPosition) > 50} && {_retargetReady};
                        private _targetMoved = _objectiveMoved || _taskMoved || _postureChanged;

                        if (_targetMoved) then {
                            private _newIndex = [
                                _group,
                                _desiredTaskPosition,
                                _waypointIndex,
                                _oldTarget,
                                _completionRadius,
                                _posture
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
                            if (_currentStatus isNotEqualTo "ARRIVED" && {_distance > _completionRadius} && {!_inCombat}) then {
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
                                        _completionRadius,
                                        _posture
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
                                if (_distance <= _completionRadius) then {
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
                                        _completionRadius,
                                        _posture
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
                                private _lastDistance = _record getOrDefault ["lastDistance", _distance];
                                private _lastProgressAt = _record getOrDefault ["lastProgressAt", _now];
                                private _inCombat = (behaviour (leader _group)) isEqualTo "COMBAT";

                                if (_distance <= (_lastDistance - 40)) then {
                                    _record set ["lastDistance", _distance];
                                    _record set ["lastProgressAt", _now];
                                } else {
                                    if (_inCombat) then {
                                        // Do not punish a group that is reacting to known threats.
                                        _record set ["lastProgressAt", _now];
                                        _record set ["lastDistance", _distance];
                                    } else {
                                        if ((_now - _lastProgressAt) >= 240) then {
                                            private _attempts = _record getOrDefault ["attempts", 1];
                                            if (_attempts < 3) then {
                                                private _newIndex = [
                                                    _group,
                                                    _targetPosition,
                                                    _waypointIndex,
                                                    _oldTarget,
                                                    _completionRadius,
                                                    _posture
                                                ] call rav_fnc_issueObjectiveWaypoint;

                                                if (_newIndex >= 0) then {
                                                    _record set ["waypointIndex", _newIndex];
                                                    _group setVariable ["rav_commander_waypoint", _newIndex];
                                                    _record set ["attempts", _attempts + 1];
                                                    _record set ["lastProgressAt", _now];
                                                    _record set ["lastDistance", _distance];
                                                    _record set ["status", "ACTIVE"];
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
                                                _record set ["failureReason", "Group made no route progress after two waypoint retries"];
                                                _record set ["terminalAt", _now];
                                                _record set ["retryAfter", _now + 300];
                                                _stats set ["failed", (_stats get "failed") + 1];
                                            };
                                        };
                                    };
                                };
                                _record set ["lastDistance", _record getOrDefault ["lastDistance", _distance]];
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
