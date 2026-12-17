/*
    Register a pre-existing landing zone or airbase.
    [_id, _side, _positionATL, _radius, _fixedWing] call rav_fnc_registerLandingZone
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_side", sideUnknown, [west]],
    ["_position", [], [[]]],
    ["_radius", 100, [0]],
    ["_fixedWing", false, [true]]
];
if (_id isEqualTo "" || {count _position < 2} || {_radius < 25} || {_radius > 1000}) exitWith {false};
if !(_side in [west, east, resistance]) exitWith {false};
private _zones = missionNamespace getVariable ["rav_landing_zones", createHashMap];
_zones set [_id, createHashMapFromArray [
    ["id", _id], ["side", _side], ["position", +_position],
    ["radius", _radius], ["fixedWing", _fixedWing],
    ["registeredAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_landing_zones", _zones];
true
