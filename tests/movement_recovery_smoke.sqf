/*
    RAV_HC_AI 1.7.0 adaptive movement and route-recovery smoke test.

    Execute on the server in a disposable mission:
        [] execVM "tests\\movement_recovery_smoke.sqf";

    Optional variables:
      rav_test_movement_group: server-local AI-only group for live state assessment.
      rav_test_movement_target: target position for the optional group test.

    The test does not issue waypoints, alter objectives, or move groups.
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

private _invalidMovement = [grpNull, [], createHashMap, diag_tickTime] call rav_fnc_assessAssignmentMovement;
[!(_invalidMovement getOrDefault ["valid", true]), "Movement assessor rejects invalid group/target inputs"] call _assert;
private _invalidRecovery = [[], [1000, 1000, 0], west, "ASSAULT", []] call rav_fnc_planRouteRecovery;
[!(_invalidRecovery getOrDefault ["valid", true]), "Route recovery planner rejects invalid endpoints"] call _assert;
private _shortRecovery = [[100, 100, 0], [200, 200, 0], west, "ASSAULT", []] call rav_fnc_planRouteRecovery;
[!(_shortRecovery getOrDefault ["valid", true]), "Route recovery planner declines short routes"] call _assert;
private _origin = missionNamespace getVariable ["rav_test_route_start", [worldSize / 2, worldSize / 2, 0]];
private _finish = missionNamespace getVariable ["rav_test_route_finish", [(_origin select 0) + 420, (_origin select 1) + 130, 0]];
private _routeRecovery = [_origin, _finish, west, "ASSAULT", []] call rav_fnc_planRouteRecovery;
[(_routeRecovery getOrDefault ["valid", false]) isEqualType true, "Route recovery planner returns a boolean validity result for a bounded route query"] call _assert;
[(_routeRecovery getOrDefault ["reason", 0]) isEqualType "", "Route recovery planner returns a textual decision reason"] call _assert;
[(_routeRecovery getOrDefault ["candidatesEvaluated", 99]) <= 6, "Route recovery planner evaluates no more than six lateral candidates"] call _assert;

private _oldBudget = missionNamespace getVariable ["rav_route_recovery_budget", 3];
missionNamespace setVariable ["rav_route_recovery_budget", 0];
private _budgetResult = [_origin, _finish, west, "ASSAULT", []] call rav_fnc_planRouteRecovery;
missionNamespace setVariable ["rav_route_recovery_budget", _oldBudget];
[!(_budgetResult getOrDefault ["valid", false]) && {(_budgetResult getOrDefault ["reason", ""]) isEqualTo "CYCLE_BUDGET_EXHAUSTED"}, "Route recovery planner respects the per-cycle work budget"] call _assert;

private _testGroup = missionNamespace getVariable ["rav_test_movement_group", grpNull];
private _testTarget = missionNamespace getVariable ["rav_test_movement_target", []];
if (!isNull _testGroup && {local _testGroup} && {count _testTarget >= 2} && {{isPlayer _x} count units _testGroup isEqualTo 0}) then {
    private _leader = leader _testGroup;
    if (!isNull _leader && {alive _leader}) then {
        private _record = createHashMapFromArray [
            ["lastPosition", getPosATL _leader],
            ["lastDistance", (getPosATL _leader) distance2D _testTarget],
            ["lastProgressAt", diag_tickTime],
            ["operationRole", "ASSAULT"]
        ];
        private _movement = [_testGroup, _testTarget, _record, diag_tickTime] call rav_fnc_assessAssignmentMovement;
        [(_movement getOrDefault ["valid", false]), "Movement assessor accepts a server-local AI group and valid target"] call _assert;
        [(_movement getOrDefault ["state", ""]) in ["MOVING", "WAITING", "COMBAT_PAUSE", "STALLED"], "Movement assessor returns a recognized state"] call _assert;
        [(_movement getOrDefault ["timeout", 0]) >= 210, "Infantry/mounted movement timeout is bounded and non-negative"] call _assert;
    } else {
        [false, "Optional movement test group has a live leader"] call _assert;
    };
};

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
{
    [(_stats getOrDefault [_x, 0]) >= 0, format ["Recovery metric %1 is non-negative", _x]] call _assert;
} forEach ["routeRecoveryQueries", "routeRecoveryCandidates", "routeRecoveryRejected", "routeRecoveryAccepted", "routeRecoveryFailed", "routeRecoveryBudgetSkipped"];

private _summary = format ["RAV movement recovery smoke test complete: %1 passed, %2 failed.", _passes, count _failures];
diag_log format ["[RAV TEST] %1 Failures: %2", _summary, _failures];
missionNamespace setVariable ["rav_test_movement_recovery_result", createHashMapFromArray [
    ["passed", _passes],
    ["failed", count _failures],
    ["failures", +_failures],
    ["checkedAt", diag_tickTime]
]];
count _failures isEqualTo 0
