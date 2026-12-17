/*
    Rejects a point inside a registered no-fly altitude band or too close to an
    active artillery impact area. It uses target positions, never hidden units.
    [_positionATL, _altitudeAGL] call rav_fnc_checkAirspaceSafety
*/
if (!isServer) exitWith {false};
params [["_position", [], [[]]], ["_altitude", 300, [0]]];
if (count _position < 2) exitWith {false};
private _zones = missionNamespace getVariable ["rav_airspace_zones", createHashMap];
private _blocked = (keys _zones) findIf {
    private _zone = _zones get _x;
    private _centre = _zone getOrDefault ["position", []];
    count _centre >= 2 &&
    {(_position distance2D _centre) <= (_zone getOrDefault ["radius", 0])} &&
    {_altitude >= (_zone getOrDefault ["minimumAltitude", 0])} &&
    {_altitude <= (_zone getOrDefault ["maximumAltitude", 3000])}
};
if (_blocked >= 0) exitWith {false};

private _fireMissions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
private _artilleryConflict = (keys _fireMissions) findIf {
    private _mission = _fireMissions get _x;
    (_mission getOrDefault ["status", ""]) isEqualTo "FIRING" &&
    {(_position distance2D (_mission getOrDefault ["target", [0,0,0]])) < 500}
};
_artilleryConflict < 0
