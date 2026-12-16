/*
    RAV 1.8.0 coordinated attack movement smoke test.

    Set these mission variables to existing server-local AI-only groups:
      rav_test_assault_group
      rav_test_support_group
      rav_test_reserve_group

    The script creates no units and does not issue waypoints. It exercises only
    the phase-state function using synthetic assignment records.
*/
if (!isServer) exitWith {false};
private _assaultGroup = missionNamespace getVariable ["rav_test_assault_group", grpNull];
private _supportGroup = missionNamespace getVariable ["rav_test_support_group", grpNull];
private _reserveGroup = missionNamespace getVariable ["rav_test_reserve_group", grpNull];
if (isNull _assaultGroup || {isNull _supportGroup} || {isNull _reserveGroup}) exitWith {
    diag_log "[RAV TEST 1.8.0] Set rav_test_assault_group, rav_test_support_group, and rav_test_reserve_group to existing groups.";
    false
};
if (!local _assaultGroup || {!local _supportGroup} || {!local _reserveGroup}) exitWith {
    diag_log "[RAV TEST 1.8.0] All supplied test groups must be server-local.";
    false
};
if ({alive _x} count units _assaultGroup isEqualTo 0 || {{alive _x} count units _supportGroup isEqualTo 0} || {{alive _x} count units _reserveGroup isEqualTo 0}) exitWith {
    diag_log "[RAV TEST 1.8.0] Each supplied test group must contain at least one living unit.";
    false
};
if (side _assaultGroup isNotEqualTo side _supportGroup || {side _assaultGroup isNotEqualTo side _reserveGroup}) exitWith {
    diag_log "[RAV TEST 1.8.0] Supplied test groups must share the same side.";
    false
};
if ({isPlayer _x} count units _assaultGroup > 0 || {{isPlayer _x} count units _supportGroup > 0} || {{isPlayer _x} count units _reserveGroup > 0}) exitWith {
    diag_log "[RAV TEST 1.8.0] Supplied test groups must be AI-only.";
    false
};

private _hadStates = !(isNil {missionNamespace getVariable "rav_attack_movement_states"});
private _originalStates = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _savedStates = createHashMap;
{_savedStates set [_x, _originalStates get _x]} forEach (keys _originalStates);
private _objectiveId = format ["RAV_TEST_ATTACK_%1", floor (diag_tickTime * 1000)];
private _objective = createHashMapFromArray [
    ["id", _objectiveId], ["side", side _assaultGroup],
    ["position", getPosATL (leader _assaultGroup)], ["status", "active"]
];
private _target = getPosATL (leader _assaultGroup);
_target set [0, (_target select 0) + 500];
private _decision = createHashMapFromArray [
    ["posture", "ATTACK"], ["attackTargetId", "RAV_TEST_TRACK"],
    ["attackTargetPosition", _target], ["attackTargetConfidence", 0.8]
];
private _supportPosition = getPosATL (leader _supportGroup);
private _initialTargetKey = format ["RAV_TEST_TRACK_%1_%2", round ((_target select 0) / 100), round ((_target select 1) / 100)];
private _reservePosition = getPosATL (leader _reserveGroup);
private _assignments = createHashMapFromArray [
    ["ASSAULT", createHashMapFromArray [
        ["objectiveId", _objectiveId], ["group", _assaultGroup], ["status", "ACTIVE"],
        ["operationRole", "ASSAULT"], ["targetPosition", getPosATL (leader _assaultGroup)],
        ["completionRadius", 100]
    ]],
    ["SUPPORT", createHashMapFromArray [
        ["objectiveId", _objectiveId], ["group", _supportGroup], ["status", "ARRIVED"],
        ["operationRole", "SUPPORT"], ["attackSupportTargetIssued", true],
        ["attackSupportTargetId", _initialTargetKey],
        ["targetPosition", _supportPosition], ["completionRadius", 100]
    ]],
    ["RESERVE", createHashMapFromArray [
        ["objectiveId", _objectiveId], ["group", _reserveGroup], ["status", "ACTIVE"],
        ["operationRole", "RESERVE"], ["targetPosition", _reservePosition],
        ["completionRadius", 100]
    ]]
];

private _supportRecord = _assignments get "SUPPORT";
_supportRecord set ["attackSupportTargetIssued", false];
_supportRecord deleteAt "attackSupportTargetId";
_assignments set ["SUPPORT", _supportRecord];
private _result = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
private _updated = _result getOrDefault ["decision", createHashMap];
private _phaseWaiting = _updated getOrDefault ["movementPhase", "UNKNOWN"];

// Simulate arrival at the current support target. The helper does not move units.
_supportRecord set ["attackSupportTargetIssued", true];
_supportRecord set ["attackSupportTargetId", _initialTargetKey];
_supportRecord set ["status", "ARRIVED"];
_assignments set ["SUPPORT", _supportRecord];
_result = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
_updated = _result getOrDefault ["decision", createHashMap];
private _phaseOne = _updated getOrDefault ["movementPhase", "UNKNOWN"];

// Verify bounded support timeout when the support element never reports ready.
private _states = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _state = _states get _objectiveId;
_state set ["phase", "SUPPORT_DEPLOYMENT"];
_state set ["phaseStartedAt", diag_tickTime - 301];
_state set ["createdAt", diag_tickTime - 301];
_state set ["targetId", _initialTargetKey];
_states set [_objectiveId, _state];
missionNamespace setVariable ["rav_attack_movement_states", _states];
_supportRecord set ["attackSupportTargetIssued", false];
_supportRecord deleteAt "attackSupportTargetId";
_supportRecord set ["status", "ACTIVE"];
_assignments set ["SUPPORT", _supportRecord];
private _timeoutResult = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
private _timeoutDecision = _timeoutResult getOrDefault ["decision", createHashMap];
private _phaseAfterTimeout = _timeoutDecision getOrDefault ["movementPhase", "UNKNOWN"];
private _supportTimedOut = _timeoutDecision getOrDefault ["supportTimedOut", false];

// Verify reserve commitment once assault reaches the tracked target area.
_states = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
_state = _states get _objectiveId;
_state set ["phase", "ASSAULT_ADVANCE"];
_state set ["phaseStartedAt", diag_tickTime - 1];
private _secondTarget = getPosATL (leader _assaultGroup);
_decision set ["attackTargetPosition", _secondTarget];
private _secondTargetKey = format ["RAV_TEST_TRACK_%1_%2", round ((_secondTarget select 0) / 100), round ((_secondTarget select 1) / 100)];
_state set ["targetId", _secondTargetKey];
_states set [_objectiveId, _state];
missionNamespace setVariable ["rav_attack_movement_states", _states];
_supportRecord set ["attackSupportTargetIssued", true];
_supportRecord set ["attackSupportTargetId", _secondTargetKey];
_supportRecord set ["status", "ARRIVED"];
_assignments set ["SUPPORT", _supportRecord];
private _assaultRecord = _assignments get "ASSAULT";
_assaultRecord set ["status", "ACTIVE"];
_assaultRecord set ["targetPosition", getPosATL (leader _assaultGroup)];
_assignments set ["ASSAULT", _assaultRecord];
_result = [_objective, _decision, _assignments] call rav_fnc_updateAttackMovementPhases;
_updated = _result getOrDefault ["decision", createHashMap];
private _phaseTwo = _updated getOrDefault ["movementPhase", "UNKNOWN"];

private _ok = _phaseWaiting isEqualTo "SUPPORT_DEPLOYMENT" && {_phaseOne isEqualTo "ASSAULT_ADVANCE"} && {_phaseAfterTimeout isEqualTo "ASSAULT_ADVANCE"} && {_supportTimedOut} && {_phaseTwo isEqualTo "RESERVE_COMMIT"} && {_updated getOrDefault ["reserveCommitted", false]};

// Restore shared phase state so the smoke test does not affect live objectives.
if (_hadStates) then {
    missionNamespace setVariable ["rav_attack_movement_states", _savedStates];
} else {
    missionNamespace setVariable ["rav_attack_movement_states", nil];
};

private _report = createHashMapFromArray [
    ["ok", _ok], ["phaseWhileSupportMoving", _phaseWaiting], ["phaseAfterSupport", _phaseOne],
    ["phaseAfterSupportTimeout", _phaseAfterTimeout], ["supportTimedOut", _supportTimedOut],
    ["phaseAfterAssault", _phaseTwo], ["reserveCommitted", _updated getOrDefault ["reserveCommitted", false]],
    ["testedAt", diag_tickTime]
];
missionNamespace setVariable ["rav_test_coordinated_attack_result", _report];
diag_log format ["[RAV TEST 1.8.0] %1: %2", if (_ok) then {"PASS"} else {"FAIL"}, _report];
_ok
