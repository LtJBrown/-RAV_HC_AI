/*
    Register a side-specific or global no-fire circle.
    [id, sideUnknown, positionATL, radius] installs the zone in all commander instances.
    [id, west, positionATL, radius] installs a side-specific zone.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_side", sideUnknown, [west]],
    ["_position", [], [[]]],
    ["_radius", 300, [0]]
];
if (_id isEqualTo "" || {count _position < 2} || {_radius < 25} || {_radius > 10000}) exitWith {false};
if !(_side in [sideUnknown, west, east, resistance]) exitWith {false};

private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
if (_activeId isEqualTo "" && {count _instances > 0}) exitWith {
    private _targets = if (_side isEqualTo sideUnknown) then {[str west, str east, str resistance]} else {[str _side]};
    private _installed = false;
    {
        private _targetId = _x;
        if (_targetId in keys _instances) then {
            private _ok = [
                _targetId,
                {
                    params ["_id", "_side", "_position", "_radius"];
                    [_id, _side, _position, _radius] call rav_fnc_registerArtilleryNoFireZone
                },
                [_id, _side, _position, _radius]
            ] call rav_fnc_withCommanderInstance;
            _installed = _installed || _ok;
        };
    } forEach _targets;
    _installed
};

private _zones = missionNamespace getVariable ["rav_artillery_no_fire_zones", createHashMap];
_zones set [_id, createHashMapFromArray [
    ["id", _id], ["side", _side], ["position", +_position],
    ["radius", _radius], ["registeredAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_artillery_no_fire_zones", _zones];
true
