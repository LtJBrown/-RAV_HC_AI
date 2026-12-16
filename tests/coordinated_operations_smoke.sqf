/*
    RAV_HC_AI 1.5.0 coordinated objective operations smoke test.

    Execute on a dedicated server in a disposable mission:
        [] execVM "tests\coordinated_operations_smoke.sqf";

    Optional missionNamespace input:
      rav_test_objective_position: ARRAY - a land position for geometry tests.

    Uses synthetic assignment and assessment records. It does not spawn units,
    change objective ownership, or issue waypoints to live groups.
*/
if (!isServer) exitWith {false};

private _failures = [];
private _passes = 0;
private _assert = {
    params ["_condition", "_label"];
    if (_condition) then {
        _passes = _passes + 1;
        diag_log format ["[RAV TEST][PASS] %1", _label];
    } else {
        _failures pushBack _label;
        diag_log format ["[RAV TEST][FAIL] %1", _label];
    };
};

private _objective = createHashMapFromArray [
    ["id", "RAV_TEST_OPS"],
    ["side", west],
    ["position", missionNamespace getVariable ["rav_test_objective_position", [5000, 5000, 0]]],
    ["priority", 75],
    ["maxGroups", 4],
    ["maxDistance", 10000],
    ["completionRadius", 100],
    ["defenseRadius", 200],
    ["status", "active"]
];
private _centre = _objective get "position";
private _target = [(_centre select 0) + 500, (_centre select 1) + 100, 0];
private _attackDecision = createHashMapFromArray [
    ["posture", "ATTACK"],
    ["attackTargetPosition", _target],
    ["attackTargetConfidence", 0.9],
    ["attackTargetId", "RAV_TEST_TRACK"],
    ["urgency", 70],
    ["reason", "Synthetic test attack decision"]
];

private _assault = [_objective, "ATTACK", 0, _attackDecision, "ASSAULT", 0] call rav_fnc_getObjectiveTaskPosition;
private _support = [_objective, "ATTACK", 1, _attackDecision, "SUPPORT", 1] call rav_fnc_getObjectiveTaskPosition;
private _reserve = [_objective, "ATTACK", 2, _attackDecision, "RESERVE", 2] call rav_fnc_getObjectiveTaskPosition;
[count _assault >= 2 && {(_assault distance2D _target) <= 160}, "ASSAULT destination uses a terrain-selected standoff near the last-known hostile track"] call _assert;
[!(surfaceIsWater _assault), "ASSAULT terrain-selected destination is not water"] call _assert;
[count _reserve >= 2 && {(_reserve distance2D _centre) < (_centre distance2D _target)}, "RESERVE staging position remains between objective and hostile track"] call _assert;
if (count _support >= 2) then {
    [!(surfaceIsWater _support), "SUPPORT terrain-selected destination is not water"] call _assert;
    [(_support distance2D _target) >= 80 && {(_support distance2D _target) <= 280}, "SUPPORT retains lateral spacing from the assault track after terrain adjustment"] call _assert;
} else {
    diag_log "[RAV TEST][WARN] SUPPORT geometry skipped because no safe land candidate was found.";
};

private _reinforceAnchor = [_objective, "REINFORCE", 0, createHashMap, "ANCHOR", 0] call rav_fnc_getObjectiveTaskPosition;
private _reinforceReserve = [_objective, "REINFORCE", 1, createHashMap, "RESERVE", 1] call rav_fnc_getObjectiveTaskPosition;
[count _reinforceAnchor >= 2 && {(_reinforceAnchor distance2D _centre) <= 67}, "REINFORCE ANCHOR selects safe terrain close to objective centre"] call _assert;
[!(surfaceIsWater _reinforceAnchor), "REINFORCE ANCHOR destination is not water"] call _assert;
[count _reinforceReserve >= 2 && {(_reinforceReserve distance2D _centre) >= 40} && {(_reinforceReserve distance2D _centre) <= 190}, "REINFORCE RESERVE receives a terrain-adjusted inner staging-ring position"] call _assert;

private _hadAssignments = !(isNil {missionNamespace getVariable "rav_commander_assignments"});
private _oldAssignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _hadOperations = !(isNil {missionNamespace getVariable "rav_objective_operations"});
private _oldOperations = missionNamespace getVariable ["rav_objective_operations", createHashMap];

private _syntheticAssignments = createHashMapFromArray [
    ["RAV_TEST_GROUP_A", createHashMapFromArray [
        ["objectiveId", "RAV_TEST_OPS"], ["status", "ACTIVE"], ["operationRole", "ASSAULT"]
    ]],
    ["RAV_TEST_GROUP_B", createHashMapFromArray [
        ["objectiveId", "RAV_TEST_OPS"], ["status", "ARRIVED"], ["operationRole", "SUPPORT"]
    ]]
];
missionNamespace setVariable ["rav_commander_assignments", _syntheticAssignments];

private _assessment = createHashMapFromArray [
    ["objectiveId", "RAV_TEST_OPS"], ["threatScore", 0.2], ["forceRatio", 2.0],
    ["attackTargetId", "RAV_TEST_TRACK"], ["attackTargetConfidence", 0.9]
];
private _assessments = createHashMapFromArray [["RAV_TEST_OPS", _assessment]];
private _holdDecision = createHashMapFromArray [["posture", "HOLD"], ["reason", "No immediate threat"]];
private _decisions = createHashMapFromArray [["RAV_TEST_OPS", _holdDecision]];

private _phaseResult = [[_objective], _assessments, _decisions] call rav_fnc_updateObjectiveOperations;
private _operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
private _operation = _operations getOrDefault ["RAV_TEST_OPS", createHashMap];
[(_operation getOrDefault ["phase", ""]) isEqualTo "CONSOLIDATING", "Mixed ACTIVE/ARRIVED assignments produce CONSOLIDATING phase"] call _assert;
[(_operation getOrDefault ["assignedGroups", 0]) isEqualTo 2, "Objective operation reports assigned group count"] call _assert;
[(((_operation getOrDefault ["roleCounts", createHashMap]) getOrDefault ["ASSAULT", 0]) isEqualTo 1), "Objective operation reports coordinated role counts"] call _assert;

{
    private _record = _syntheticAssignments get _x;
    _record set ["status", "ARRIVED"];
    _syntheticAssignments set [_x, _record];
} forEach (keys _syntheticAssignments);
missionNamespace setVariable ["rav_commander_assignments", _syntheticAssignments];
_phaseResult = [[_objective], _assessments, _decisions] call rav_fnc_updateObjectiveOperations;
_operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
_operation = _operations getOrDefault ["RAV_TEST_OPS", createHashMap];
[(_operation getOrDefault ["phase", ""]) isEqualTo "ON_STATION", "All ARRIVED assignments produce ON_STATION phase"] call _assert;

_assessment set ["threatScore", 2.0];
_assessment set ["forceRatio", 0.5];
_assessments set ["RAV_TEST_OPS", _assessment];
private _defendDecision = createHashMapFromArray [["posture", "DEFEND"], ["reason", "Synthetic threat"]];
_decisions set ["RAV_TEST_OPS", _defendDecision];
_phaseResult = [[_objective], _assessments, _decisions] call rav_fnc_updateObjectiveOperations;
_operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
_operation = _operations getOrDefault ["RAV_TEST_OPS", createHashMap];
[(_operation getOrDefault ["phase", ""]) isEqualTo "CONTESTED", "Severe force deficit produces CONTESTED phase"] call _assert;
[((_phaseResult getOrDefault ["phaseChanges", 0]) isEqualTo 1), "Objective phase transition is counted"] call _assert;

// Restore mission state exactly as it was before the smoke test.
if (_hadAssignments) then {
    missionNamespace setVariable ["rav_commander_assignments", _oldAssignments];
} else {
    missionNamespace setVariable ["rav_commander_assignments", nil];
};
if (_hadOperations) then {
    missionNamespace setVariable ["rav_objective_operations", _oldOperations];
} else {
    missionNamespace setVariable ["rav_objective_operations", nil];
};

private _summary = format ["RAV coordinated operations smoke test complete: %1 passed, %2 failed.", _passes, count _failures];
diag_log format ["[RAV TEST] %1 Failures: %2", _summary, _failures];
missionNamespace setVariable ["rav_test_coordinated_operations_result", createHashMapFromArray [
    ["passed", _passes],
    ["failed", count _failures],
    ["failures", +_failures],
    ["checkedAt", diag_tickTime]
]];
count _failures isEqualTo 0
