/*
    RAV_HC_AI 1.6.0 approach-route and overwatch smoke test.

    Execute on a dedicated server in a disposable mission:
        [] execVM "tests\\approach_overwatch_smoke.sqf";

    Optional input:
      rav_test_terrain_position: known land position used as the test origin.

    This test does not spawn units, alter objectives, change group AI, or issue
    waypoints. Visibility is map/terrain dependent, so it checks the selector's
    result contract rather than requiring a visible candidate on every map.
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

private _origin = missionNamespace getVariable ["rav_test_terrain_position", [worldSize / 2, worldSize / 2, 0]];
private _start = +_origin;
private _end = [(_origin select 0) + 420, (_origin select 1) + 110, 0];
private _objective = [(_origin select 0) + 500, (_origin select 1), 0];
private _threat = [(_origin select 0) + 720, (_origin select 1) + 80, 0];
private _contacts = [createHashMapFromArray [
    ["id", "RAV_TEST_TRACK"],
    ["side", east],
    ["observerSide", west],
    ["position", +_threat],
    ["confidence", 0.8],
    ["strength", 4],
    ["category", "ARMORED"],
    ["expiresAt", diag_tickTime + 300]
]];

private _cacheNames = ["rav_approach_route_cache", "rav_overwatch_position_cache", "rav_tactical_position_cache"];
private _savedCaches = createHashMap;
private _cacheExisted = createHashMap;
{
    _cacheExisted set [_x, !(isNil {missionNamespace getVariable _x})];
    _savedCaches set [_x, missionNamespace getVariable [_x, createHashMap]];
    missionNamespace setVariable [_x, createHashMap];
} forEach _cacheNames;
private _hadStats = !(isNil {missionNamespace getVariable "rav_positioning_cycle_stats"});
private _oldStats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
missionNamespace setVariable ["rav_positioning_cycle_stats", createHashMap];

private _route = [_start, _end, west, "ASSAULT", _contacts] call rav_fnc_evaluateApproachRoute;
[(_route getOrDefault ["valid", false]), "Approach evaluator returns a valid result for valid endpoints"] call _assert;
[(_route getOrDefault ["sampleCount", 0]) >= 3 && {(_route getOrDefault ["sampleCount", 0]) <= 6}, "Approach evaluator uses three to six bounded samples"] call _assert;
[(_route getOrDefault ["score", -1]) >= 0, "Approach risk score is non-negative"] call _assert;
[(_route getOrDefault ["hostileTracksEvaluated", 0]) <= 3, "Approach evaluator limits hostile track evaluations"] call _assert;

private _routeStatsBefore = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
private _routeHitsBefore = _routeStatsBefore getOrDefault ["approachCacheHits", 0];
private _routeRepeat = [_start, _end, west, "ASSAULT", _contacts] call rav_fnc_evaluateApproachRoute;
private _routeStatsAfter = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
[(_routeStatsAfter getOrDefault ["approachCacheHits", 0]) isEqualTo (_routeHitsBefore + 1), "Repeated approach query is served from bounded cache"] call _assert;
[(_routeRepeat getOrDefault ["sampleCount", -1]) isEqualTo (_route getOrDefault ["sampleCount", -2]), "Cached approach result preserves sampling metadata"] call _assert;

private _overwatch = [_objective, _objective, _threat, 1, _start, west, _contacts] call rav_fnc_selectOverwatchPosition;
private _overwatchPosition = _overwatch getOrDefault ["position", []];
[count _overwatchPosition >= 2, "Overwatch selector returns a usable position or terrain fallback"] call _assert;
[(_overwatch getOrDefault ["reason", ""]) in ["OVERWATCH_WITH_APPROXIMATE_LINE_OF_SIGHT", "NO_CLEAR_LAST_KNOWN_LINE_OF_SIGHT"], "Overwatch result distinguishes approximate LOS from fallback"] call _assert;
[(_overwatch getOrDefault ["candidatesEvaluated", 99]) <= 7, "Overwatch selection evaluates at most seven candidate preferences"] call _assert;

private _overwatchStatsBefore = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
private _overwatchHitsBefore = _overwatchStatsBefore getOrDefault ["overwatchCacheHits", 0];
private _overwatchRepeat = [_objective, _objective, _threat, 1, _start, west, _contacts] call rav_fnc_selectOverwatchPosition;
private _overwatchStatsAfter = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
[(_overwatchStatsAfter getOrDefault ["overwatchCacheHits", 0]) isEqualTo (_overwatchHitsBefore + 1), "Repeated overwatch query is served from bounded cache"] call _assert;
[count (_overwatchRepeat getOrDefault ["position", []]) >= 2, "Cached overwatch result retains a position"] call _assert;

private _invalidRoute = [[], _end, west, "ASSAULT", []] call rav_fnc_evaluateApproachRoute;
[!(_invalidRoute getOrDefault ["valid", true]), "Invalid route endpoints are rejected cleanly"] call _assert;

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
{
    [(_stats getOrDefault [_x, -1]) >= 0, format ["Metric %1 remains non-negative", _x]] call _assert;
} forEach ["approachQueries", "approachCacheHits", "approachSamples", "approachVisibleSamples", "approachWaterSamples", "overwatchQueries", "overwatchCacheHits", "overwatchCandidatesEvaluated", "overwatchCandidatesVisible", "overwatchNoLOS"];

{
    if (_cacheExisted get _x) then {
        missionNamespace setVariable [_x, _savedCaches get _x];
    } else {
        missionNamespace setVariable [_x, nil];
    };
} forEach _cacheNames;
if (_hadStats) then {
    missionNamespace setVariable ["rav_positioning_cycle_stats", _oldStats];
} else {
    missionNamespace setVariable ["rav_positioning_cycle_stats", nil];
};

private _summary = format ["RAV approach/overwatch smoke test complete: %1 passed, %2 failed.", _passes, count _failures];
diag_log format ["[RAV TEST] %1 Failures: %2", _summary, _failures];
missionNamespace setVariable ["rav_test_approach_overwatch_result", createHashMapFromArray [
    ["passed", _passes],
    ["failed", count _failures],
    ["failures", +_failures],
    ["checkedAt", diag_tickTime]
]];
count _failures isEqualTo 0
