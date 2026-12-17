/*
    Validate a pickup/destination point against side-owned landing-zone records.
    If no zones are configured for the side, only helicopter missions may use
    unrestricted coordinates; fixed-wing missions always require a runway zone.
    [_side, _positionATL, _fixedWing] call rav_fnc_isLandingZoneValid
*/
if (!isServer) exitWith {false};
params [
    ["_side", sideUnknown, [west]],
    ["_position", [], [[]]],
    ["_fixedWing", false, [true]]
];
if !(_side in [west, east, resistance] && {count _position >= 2}) exitWith {false};
private _zones = missionNamespace getVariable ["rav_landing_zones", createHashMap];
private _sideZones = (keys _zones) select {
    ((_zones get _x) getOrDefault ["side", sideUnknown]) isEqualTo _side
};
if (count _sideZones isEqualTo 0) exitWith {!_fixedWing};
(_sideZones findIf {
    private _zone = _zones get _x;
    (!_fixedWing || {_zone getOrDefault ["fixedWing", false]}) &&
    {(_zone getOrDefault ["position", [0,0,0]]) distance2D _position <= (_zone getOrDefault ["radius", 0])}
}) >= 0
