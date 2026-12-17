/*
    Eden Module_F callback for a no-fly circular altitude band.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};
private _id = _logic getVariable ["RAV_ZoneId", ""];
if (_id isEqualTo "") then {_id = format ["RAV_NOFLY_%1", floor (diag_tickTime * 1000)];};
private _result = [
    _id, getPosATL _logic,
    _logic getVariable ["RAV_Radius", 500],
    _logic getVariable ["RAV_MinAltitude", 0],
    _logic getVariable ["RAV_MaxAltitude", 3000]
] call rav_fnc_registerAirspaceZone;
["Eden no-fly zone %1: %2.", [_id, if (_result) then {"registered"} else {"rejected"}]] call rav_fnc_log;
_result
