/*
    RAV_HC_AI 1.3.0 tactical doctrine smoke test.

    Execute on the dedicated server from a disposable test mission:
        [] execVM "tests\tactical_doctrine_smoke.sqf";

    Optional missionNamespace inputs:
      rav_test_objective_position: ARRAY - a land position for ring geometry.
      rav_test_group: GROUP - optional server-local AI-only group for posture
                              apply/restore testing.

    The script does not spawn units, create objectives, or alter live mission
    contacts. It uses synthetic records and restores an optional test group.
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
    ["id", "RAV_TEST_OBJECTIVE"],
    ["side", west],
    ["position", missionNamespace getVariable ["rav_test_objective_position", [5000, 5000, 0]]],
    ["priority", 75],
    ["maxGroups", 4],
    ["maxDistance", 10000],
    ["completionRadius", 100],
    ["defenseRadius", 200],
    ["status", "active"]
];

private _mkAssessment = {
    params ["_threat", "_defense", "_ratio", ["_target", [], [[]]], ["_confidence", 0, [0]]];
    createHashMapFromArray [
        ["objectiveId", "RAV_TEST_OBJECTIVE"],
        ["side", west],
        ["threatScore", _threat],
        ["defenseScore", _defense],
        ["forceRatio", _ratio],
        ["attackTargetPosition", +_target],
        ["attackTargetId", "RAV_TEST_CONTACT"],
        ["attackTargetConfidence", _confidence]
    ]
};

private _cases = [
    ["DEFEND", [10, 2, 0.2, [5200, 5200, 0], 0.9]],
    ["REINFORCE", [10, 10, 1.0, [5200, 5200, 0], 0.9]],
    ["ATTACK", [10, 18, 1.8, [5200, 5200, 0], 0.9]],
    ["HOLD", [0.1, 8, 80, [], 0]]
];

{
    private _expected = _x select 0;
    private _assessmentData = _x select 1;
    private _assessment = _assessmentData call _mkAssessment;
    private _assessmentMap = createHashMapFromArray [["RAV_TEST_OBJECTIVE", _assessment]];
    private _decisionMap = [[_objective], _assessmentMap] call rav_fnc_makeTacticalDecisions;
    private _actual = (_decisionMap get "RAV_TEST_OBJECTIVE") get "posture";
    [(_actual isEqualTo _expected), format ["Posture threshold selects %1 (received %2)", _expected, _actual]] call _assert;
} forEach _cases;

private _defend0 = [_objective, "DEFEND", 0, createHashMap] call rav_fnc_getObjectiveTaskPosition;
private _defend1 = [_objective, "DEFEND", 1, createHashMap] call rav_fnc_getObjectiveTaskPosition;
if !(surfaceIsWater _defend0 || {surfaceIsWater _defend1}) then {
    [(_defend0 distance2D _defend1) > 50, "DEFEND assigns distinct positions around the objective"] call _assert;
} else {
    diag_log "[RAV TEST][WARN] Ring geometry separation skipped because one generated test point is over water.";
};

private _attackPosition = [5200, 5200, 0];
private _attackDecision = createHashMapFromArray [
    ["attackTargetPosition", _attackPosition],
    ["attackTargetConfidence", 0.9]
];
private _resolvedAttack = [_objective, "ATTACK", 0, _attackDecision] call rav_fnc_getObjectiveTaskPosition;
[(_resolvedAttack distance2D _attackPosition) < 1, "ATTACK destination uses the selected last-known hostile track"] call _assert;

private _holdObjective = createHashMapFromArray [["position", [5000, 5000, 0]]];
private _resolvedHold = [_holdObjective, "HOLD", 0, createHashMap] call rav_fnc_getObjectiveTaskPosition;
[(_resolvedHold distance2D (_holdObjective get "position")) < 1, "New HOLD assignments use the objective centre"] call _assert;

private _snapshot = createHashMapFromArray [["groups", []]];
private _testContact = createHashMapFromArray [
    ["id", "RAV_TEST_CONTACT"],
    ["side", east],
    ["observerSide", west],
    ["position", [5300, 5250, 0]],
    ["strength", 5],
    ["confidence", 0.9],
    ["category", "ARMORED"],
    ["errorMargin", 100]
];
private _assessments = [_snapshot, [_objective], [_testContact]] call rav_fnc_assessObjectives;
private _track = (_assessments get "RAV_TEST_OBJECTIVE") get "attackTargetId";
[(_track isEqualTo "RAV_TEST_CONTACT"), "Objective assessment selects the hostile contact track"] call _assert;

private _testGroup = missionNamespace getVariable ["rav_test_group", grpNull];
if (!isNull _testGroup && {local _testGroup} && {{isPlayer _x} count units _testGroup isEqualTo 0} && {{alive _x} count units _testGroup > 0}) then {
    private _before = [combatBehaviour _testGroup, combatMode _testGroup, speedMode _testGroup, formation _testGroup];
    private _applied = [_testGroup, "ATTACK"] call rav_fnc_applyTacticalPosture;
    private _attackApplied = _applied && {(combatMode _testGroup) isEqualTo "RED"} && {(speedMode _testGroup) isEqualTo "FULL"};
    [ _attackApplied, "ATTACK posture applies RED / FULL group settings"] call _assert;
    [_testGroup, "", true] call rav_fnc_applyTacticalPosture;
    private _after = [combatBehaviour _testGroup, combatMode _testGroup, speedMode _testGroup, formation _testGroup];
    [_after isEqualTo _before, "Posture release restores original group settings"] call _assert;
} else {
    diag_log "[RAV TEST][INFO] Optional group mode test skipped; set missionNamespace variable rav_test_group to a server-local AI-only group.";
};

private _summary = format ["RAV tactical smoke test complete: %1 passed, %2 failed.", _passes, count _failures];
diag_log format ["[RAV TEST] %1 Failures: %2", _summary, _failures];
missionNamespace setVariable ["rav_test_tactical_doctrine_result", createHashMapFromArray [
    ["passed", _passes],
    ["failed", count _failures],
    ["failures", +_failures],
    ["checkedAt", diag_tickTime]
]];
count _failures isEqualTo 0
