/*
    Register a shared circular no-fly altitude band.
    [_id, _positionATL, _radius, _minAltitudeAGL, _maxAltitudeAGL] call rav_fnc_registerAirspaceZone
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_position", [], [[]]],
    ["_radius", 500, [0]],
    ["_minimumAltitude", 0, [0]],
    ["_maximumAltitude", 3000, [0]]
];
if (_id isEqualTo "" || {count _position < 2} || {_radius < 25} || {_radius > 20000}) exitWith {false};
if (_minimumAltitude < 0 || {_maximumAltitude <= _minimumAltitude}) exitWith {false};
private _zones = missionNamespace getVariable ["rav_airspace_zones", createHashMap];
_zones set [_id, createHashMapFromArray [
    ["id", _id], ["position", +_position], ["radius", _radius],
    ["minimumAltitude", _minimumAltitude], ["maximumAltitude", _maximumAltitude],
    ["registeredAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_airspace_zones", _zones];
true
