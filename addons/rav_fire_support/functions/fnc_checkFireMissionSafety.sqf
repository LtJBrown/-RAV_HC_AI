/*
    Safety gate for an artillery target. Rejects danger-close friendlies,
    civilians and configured no-fire zones.
    [_side, _targetATL, _dangerRadius] call rav_fnc_checkFireMissionSafety
*/
if (!isServer) exitWith {false};
params [
    ["_side", sideUnknown, [west]],
    ["_target", [], [[]]],
    ["_dangerRadius", 250, [0]]
];
if !(_side in [west, east, resistance]) exitWith {false};
if (count _target < 2) exitWith {false};

private _friendlyOrCivilian = allUnits findIf {
    alive _x &&
    {
        private _unitSide = side group _x;
        (_unitSide isEqualTo _side || {_unitSide isEqualTo civilian}) &&
        {(getPosATL _x) distance2D _target <= _dangerRadius}
    }
};
if (_friendlyOrCivilian >= 0) exitWith {false};

private _zones = missionNamespace getVariable ["rav_artillery_no_fire_zones", createHashMap];
private _blocked = (keys _zones) findIf {
    private _zone = _zones get _x;
    private _zoneSide = _zone getOrDefault ["side", sideUnknown];
    private _centre = _zone getOrDefault ["position", []];
    private _radius = _zone getOrDefault ["radius", 0];
    count _centre >= 2 &&
    {_zoneSide in [sideUnknown, _side]} &&
    {(_centre distance2D _target) <= _radius}
};
_blocked < 0
