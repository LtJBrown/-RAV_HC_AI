/*
    Removes an artillery registration only when it is not conducting a fire mission.
    [_id] call rav_fnc_unregisterArtilleryBattery
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _batteries = missionNamespace getVariable ["rav_artillery_batteries", createHashMap];
private _record = _batteries getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0) exitWith {false};
if ((_record getOrDefault ["status", ""]) isEqualTo "FIRING") exitWith {false};
private _gun = _record getOrDefault ["gun", objNull];
if (!isNull _gun) then {
    _gun setVariable ["rav_artillery_battery_id", nil, true];
    _gun setVariable ["rav_artillery_battery_side", nil, true];
};
_batteries deleteAt _id;
missionNamespace setVariable ["rav_artillery_batteries", _batteries];
true
