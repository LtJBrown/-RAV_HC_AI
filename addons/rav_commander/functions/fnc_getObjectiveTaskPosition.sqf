/*
    Resolves the tactical destination for one group/objective assignment.
    DEFEND groups receive distinct positions on a ring around the objective.
    ATTACK groups move toward a sufficiently confident last-known enemy track.
    REINFORCE and HOLD use the objective centre.

    [_objective, _posture, _slotIndex, _decision] call rav_fnc_getObjectiveTaskPosition
*/
if (!isServer) exitWith {[]};
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_posture", "HOLD", [""]],
    ["_slotIndex", 0, [0]],
    ["_decision", createHashMap, [createHashMap]]
];

private _centre = _objective getOrDefault ["position", []];
if (count _centre < 2) exitWith {[]};

if (_posture isEqualTo "ATTACK") exitWith {
    private _target = _decision getOrDefault ["attackTargetPosition", []];
    private _confidence = _decision getOrDefault ["attackTargetConfidence", 0];
    if (count _target >= 2 && {_confidence >= 0.3}) then {+_target} else {+_centre}
};

if (_posture isEqualTo "DEFEND") exitWith {
    private _maxGroups = (_objective getOrDefault ["maxGroups", 2]) max 1;
    private _radius = ((_objective getOrDefault ["defenseRadius", 150]) max 75) min 600;
    private _slot = (floor _slotIndex) mod _maxGroups;
    private _angle = _slot * (360 / _maxGroups);
    private _xPos = (_centre select 0) + ((sin _angle) * _radius);
    private _yPos = (_centre select 1) + ((cos _angle) * _radius);
    private _candidate = [_xPos, _yPos, if (count _centre > 2) then {_centre select 2} else {0}];
    if (surfaceIsWater _candidate) then {+_centre} else {_candidate}
};

+_centre
