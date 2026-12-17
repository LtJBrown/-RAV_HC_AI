/*
    Eden Module_F callback. Synchronize an existing aircraft.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};
private _vehicles = (synchronizedObjects _logic) select {!isNull _x && {_x isKindOf "Air"}};
private _vehicle = if (count _vehicles > 0) then {_vehicles select 0} else {objNull};
if (isNull _vehicle) exitWith {["Aircraft module has no synchronized aircraft."] call rav_fnc_log; false};
private _id = _logic getVariable ["RAV_AssetId", ""];
if (_id isEqualTo "") then {_id = format ["RAV_AIR_%1", netId _vehicle];};
private _result = [
    _id, _vehicle,
    _logic getVariable ["RAV_Role", "MULTI"],
    _logic getVariable ["RAV_Priority", 50],
    _logic getVariable ["RAV_Capacity", -1],
    _logic getVariable ["RAV_MinFuel", 0.25]
] call rav_fnc_registerAirAsset;
["Eden aircraft asset %1: %2.", [_id, if (_result) then {"registered"} else {"rejected"}]] call rav_fnc_log;
_result
