/*
    Unregister an idle vehicle recovery platform.
    Active recovery platforms cannot be removed until their tow is complete.
    [_id] call rav_fnc_unregisterVehicleRecoveryAsset
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
if (_id isEqualTo "") exitWith {false};
private _pool = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
private _record = _pool getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0) exitWith {false};
if !((_record getOrDefault ["status", ""]) isEqualTo "AVAILABLE") exitWith {false};
private _vehicle = _record getOrDefault ["vehicle", objNull];
private _group = _record getOrDefault ["group", grpNull];
if (!isNull _vehicle) then {
    _vehicle setVariable ["rav_vehicle_recovery_registered", nil, true];
    _vehicle setVariable ["rav_vehicle_recovery_status", nil, true];
};
if (!isNull _group) then {_group setVariable ["rav_vehicle_recovery_status", nil, true]};
_pool deleteAt _id;
missionNamespace setVariable ["rav_vehicle_recovery_assets", _pool];
true
