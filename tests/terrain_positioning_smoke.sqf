/*
    RAV_HC_AI 1.5.0 terrain-aware position selection smoke test.

    Execute on a dedicated server in a disposable mission:
        [] execVM "tests\terrain_positioning_smoke.sqf";

    Optional missionNamespace input:
      rav_test_terrain_position: ARRAY - a known land position to use as the test origin.

    The test only evaluates and reads positions. It does not create units,
    change objectives, modify terrain objects, or issue waypoints.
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
private _threat = [(_origin select 0) + 300, (_origin select 1) + 100, 0];
private _hadCache = !(isNil {missionNamespace getVariable "rav_tactical_position_cache"});
private _oldCache = missionNamespace getVariable ["rav_tactical_position_cache", createHashMap];
private _hadStats = !(isNil {missionNamespace getVariable "rav_positioning_cycle_stats"});
private _oldStats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
missionNamespace setVariable ["rav_tactical_position_cache", createHashMap];
missionNamespace setVariable ["rav_positioning_cycle_stats", createHashMapFromArray [
    ["queries", 0], ["cacheHits", 0], ["candidatesEvaluated", 0],
    ["waterRejected", 0], ["slopeRejected", 0], ["noSafeCandidate", 0]
]];

private _cases = [
    ["DEFEND", "DEFENDER", 80],
    ["DEFEND", "SECURITY", 80],
    ["ATTACK", "ASSAULT", 90],
    ["ATTACK", "SUPPORT", 85],
    ["ATTACK", "RESERVE", 75],
    ["REINFORCE", "RESERVE", 65],
    ["HOLD", "GARRISON", 65]
];

{
    _x params ["_posture", "_role", "_radius"];
    private _result = [_origin, _posture, _role, _threat, _radius] call rav_fnc_selectTacticalPosition;
    private _position = _result getOrDefault ["position", []];
    private _label = format ["%1/%2 returns a 2D/3D position", _posture, _role];
    [count _position >= 2, _label] call _assert;

    if (count _position >= 2) then {
        [!(surfaceIsWater _position), format ["%1/%2 selected position is not water", _posture, _role]] call _assert;
        [(_position distance2D _origin) <= (_radius + 2), format ["%1/%2 stays within configured terrain search radius", _posture, _role]] call _assert;
    };

    [(_result getOrDefault ["slopePercent", 1000]) <= 45, format ["%1/%2 respects maximum slope threshold", _posture, _role]] call _assert;
    [(_result getOrDefault ["structurePenalty", -1]) >= 0, format ["%1/%2 exposes its near-structure penalty metric", _posture, _role]] call _assert;
    [(_result getOrDefault ["candidatesEvaluated", 99]) <= 17, format ["%1/%2 evaluates a bounded candidate set", _posture, _role]] call _assert;
} forEach _cases;

private _cacheBefore = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
private _hitsBefore = _cacheBefore getOrDefault ["cacheHits", 0];
private _repeat = [_origin, "DEFEND", "DEFENDER", _threat, 80] call rav_fnc_selectTacticalPosition;
private _cacheAfter = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
[(_cacheAfter getOrDefault ["cacheHits", 0]) isEqualTo (_hitsBefore + 1), "Repeated identical terrain query is served from cache"] call _assert;
[(_repeat getOrDefault ["reason", ""]) isNotEqualTo "", "Selection result exposes a diagnostic reason"] call _assert;

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
[(_stats getOrDefault ["queries", -1]) >= count _cases, "Positioning query counter records all test cases"] call _assert;
[(_stats getOrDefault ["candidatesEvaluated", -1]) >= 0, "Positioning candidate counter remains non-negative"] call _assert;

if (_hadCache) then {
    missionNamespace setVariable ["rav_tactical_position_cache", _oldCache];
} else {
    missionNamespace setVariable ["rav_tactical_position_cache", nil];
};
if (_hadStats) then {
    missionNamespace setVariable ["rav_positioning_cycle_stats", _oldStats];
} else {
    missionNamespace setVariable ["rav_positioning_cycle_stats", nil];
};

private _summary = format ["RAV terrain-positioning smoke test complete: %1 passed, %2 failed.", _passes, count _failures];
diag_log format ["[RAV TEST] %1 Failures: %2", _summary, _failures];
missionNamespace setVariable ["rav_test_terrain_positioning_result", createHashMapFromArray [
    ["passed", _passes],
    ["failed", count _failures],
    ["failures", +_failures],
    ["checkedAt", diag_tickTime]
]];
count _failures isEqualTo 0
