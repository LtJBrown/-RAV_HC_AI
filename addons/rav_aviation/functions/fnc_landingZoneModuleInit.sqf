/*
    Eden Module_F callback for an existing map landing area.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};
private _sideText = toLower (_logic getVariable ["RAV_Side", "west"]);
private _side = switch (_sideText) do {
    case "west": {west}; case "east": {east}; case "resistance": {resistance}; default {sideUnknown};
};
private _id = _logic getVariable ["RAV_ZoneId", ""];
if (_id isEqualTo "") then {_id = format ["RAV_LZ_%1", floor (diag_tickTime * 1000)];};
private _result = [
    _id, _side, getPosATL _logic,
    _logic getVariable ["RAV_Radius", 100],
    _logic getVariable ["RAV_FixedWing", false]
] call rav_fnc_registerLandingZone;
["Eden landing zone %1: %2.", [_id, if (_result) then {"registered"} else {"rejected"}]] call rav_fnc_log;
_result
