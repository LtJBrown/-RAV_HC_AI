/* Register a mission-lifetime RAV territory/sector definition. Shared definition; per-side derived state remains isolated. */
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]], ["_position", [], [[]]], ["_radius", 800, [0]],
    ["_priority", 50, [0]], ["_captureDuration", 120, [0]], ["_initialOwner", sideUnknown, [west]]
];
if (_id isEqualTo "" || {count _position < 2}) exitWith {false};
if !((_position select 0) isEqualType 0 && {(_position select 1) isEqualType 0}) exitWith {false};
if (_radius < 100 || {_radius > 5000} || {_captureDuration < 15} || {_captureDuration > 1800}) exitWith {false};
if !(_initialOwner in [sideUnknown, west, east, resistance]) exitWith {false};

private _definitions = missionNamespace getVariable ["rav_sector_definitions", createHashMap];
private _previous = _definitions getOrDefault [_id, createHashMap];
_definitions set [_id, createHashMapFromArray [
    ["id", _id], ["position", +_position], ["radius", _radius],
    ["priority", (_priority max 0) min 100], ["captureDuration", _captureDuration],
    ["initialOwner", if (count _previous > 0) then {_previous getOrDefault ["initialOwner", _initialOwner]} else {_initialOwner}],
    ["updatedAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_sector_definitions", _definitions];
true
