/*
    Unregister an aircraft only when it is not committed to an active mission.
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
private _record = _assets getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0 || {(_record getOrDefault ["status", ""]) isEqualTo "ASSIGNED"}) exitWith {false};
private _vehicle = _record getOrDefault ["vehicle", objNull];
if (!isNull _vehicle) then {
    _vehicle setVariable ["rav_air_asset_id", nil, true];
    _vehicle setVariable ["rav_air_asset_status", "UNREGISTERED", true];
};
_assets deleteAt _id;
missionNamespace setVariable ["rav_air_assets", _assets];
true
