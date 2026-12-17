/*
    Eden Module_F callback. Synchronize exactly one existing artillery vehicle.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};
private _vehicles = (synchronizedObjects _logic) select {
    !isNull _x && {_x isKindOf "AllVehicles"} && {!(_x isKindOf "Air")}
};
private _gun = if (count _vehicles > 0) then {_vehicles select 0} else {objNull};
if (isNull _gun) exitWith {
    ["Artillery Eden module has no synchronized ground artillery vehicle."] call rav_fnc_log;
    false
};
private _id = _logic getVariable ["RAV_AssetId", ""];
if (_id isEqualTo "") then {_id = format ["RAV_ARTY_%1", netId _gun];};
private _result = [
    _id, _gun,
    _logic getVariable ["RAV_Priority", 50],
    _logic getVariable ["RAV_MinimumReserve", 2],
    _logic getVariable ["RAV_MaxRange", 20000]
] call rav_fnc_registerArtilleryBattery;
["Eden artillery battery %1: %2.", [_id, if (_result) then {"registered"} else {"rejected"}]] call rav_fnc_log;
_result
