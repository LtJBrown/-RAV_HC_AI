/*
    Readiness report for one registered aircraft.
    [_id] call rav_fnc_getAirAssetReadiness
*/
params [["_id", "", [""]]];
private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
private _asset = _assets getOrDefault [_id, createHashMap];
if (count _asset isEqualTo 0) exitWith {createHashMapFromArray [["ready", false], ["reason", "NOT_REGISTERED"]]};
private _vehicle = _asset getOrDefault ["vehicle", objNull];
private _crew = _asset getOrDefault ["crewGroup", grpNull];
private _reason = "READY";
private _ready = true;
if (isNull _vehicle || {!alive _vehicle}) then {_ready = false; _reason = "AIRCRAFT_LOST";};
if (_ready && {!local _vehicle}) then {_ready = false; _reason = "WAIT_LOCALITY";};
if (_ready && {fuel _vehicle < (_asset getOrDefault ["minimumFuel", 0.25])}) then {_ready = false; _reason = "LOW_FUEL";};
if (_ready && {isNull _crew || {!local _crew} || {{alive _x && {!isPlayer _x}} count units _crew < 1}}) then {_ready = false; _reason = "CREW_UNAVAILABLE";};
if (_ready && {damage _vehicle >= 0.8}) then {_ready = false; _reason = "AIRCRAFT_DAMAGED";};
createHashMapFromArray [
    ["ready", _ready], ["reason", _reason],
    ["fuel", if (isNull _vehicle) then {0} else {fuel _vehicle}],
    ["damage", if (isNull _vehicle) then {1} else {damage _vehicle}],
    ["side", _asset getOrDefault ["side", sideUnknown]],
    ["status", _asset getOrDefault ["status", "UNKNOWN"]]
]
