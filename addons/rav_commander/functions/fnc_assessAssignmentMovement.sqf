/*
    Assesses movement progress for one active objective assignment.

    Bounded heuristic based on leader displacement, distance-to-task improvement,
    mounted state, AI combat behavior, and elapsed time without measurable progress.
    It does not inspect the engine's internal path solution or infer physical entrapment.

    [_group, _targetPosition, _record, _now] call rav_fnc_assessAssignmentMovement

    Returns MOVING, WAITING, COMBAT_PAUSE, STALLED, or INVALID with measurements.
*/
if (!isServer) exitWith {createHashMapFromArray [["state", "INVALID"], ["valid", false]]};
params [
    ["_group", grpNull],
    ["_targetPosition", [], [[]]],
    ["_record", createHashMap, [createHashMap]],
    ["_now", diag_tickTime, [0]]
];

if (isNull _group || {count _targetPosition < 2}) exitWith {
    createHashMapFromArray [["state", "INVALID"], ["valid", false], ["reason", "INVALID_GROUP_OR_TARGET"]]
};
private _leader = leader _group;
if (isNull _leader || {!alive _leader}) exitWith {
    createHashMapFromArray [["state", "INVALID"], ["valid", false], ["reason", "INVALID_LEADER"]]
};

private _position = getPosATL _leader;
private _distance = _position distance2D _targetPosition;
private _previousPosition = _record getOrDefault ["lastPosition", _position];
if (count _previousPosition < 2) then {_previousPosition = _position};
private _previousDistance = _record getOrDefault ["lastDistance", _distance];
private _lastProgressAt = _record getOrDefault ["lastProgressAt", _now];
private _displacement = _position distance2D _previousPosition;
private _distanceGain = _previousDistance - _distance;
private _leaderVehicle = vehicle _leader;
private _mounted = _leaderVehicle isNotEqualTo _leader && {alive _leaderVehicle};
private _inCombat = (behaviour _leader) isEqualTo "COMBAT";
private _role = _record getOrDefault ["operationRole", ""];

private _distanceProgressThreshold = if (_mounted) then {35} else {25};
private _displacementThreshold = if (_mounted) then {55} else {35};
private _progress = _distanceGain >= _distanceProgressThreshold || {
    _displacement >= _displacementThreshold && {_distance <= (_previousDistance + 30)}
};

private _timeout = if (_mounted) then {300} else {210};
if (_distance > 4000) then {_timeout = _timeout + 60};
if (_role in ["SUPPORT", "RESERVE"]) then {_timeout = _timeout + 30};
private _secondsWithoutProgress = (_now - _lastProgressAt) max 0;
private _state = if (_inCombat) then {
    "COMBAT_PAUSE"
} else {
    if (_progress) then {"MOVING"} else {
        if (_secondsWithoutProgress >= _timeout) then {"STALLED"} else {"WAITING"}
    }
};

createHashMapFromArray [
    ["valid", true], ["state", _state], ["position", _position],
    ["distance", _distance], ["previousDistance", _previousDistance],
    ["distanceGain", _distanceGain], ["displacement", _displacement],
    ["secondsWithoutProgress", _secondsWithoutProgress], ["timeout", _timeout],
    ["progress", _progress], ["inCombat", _inCombat], ["mounted", _mounted]
]
