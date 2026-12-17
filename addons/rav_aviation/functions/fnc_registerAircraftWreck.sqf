/*
    Register a real downed aircraft object as a recoverable wreck.
    [_wreckId, _wreckObject, _side, _sourceAirAssetId] call rav_fnc_registerAircraftWreck
    Wrecks remain physical world objects; no replacement aircraft is spawned.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_wreck", objNull, [objNull]],
    ["_side", sideUnknown, [west]],
    ["_sourceAssetId", "", [""]]
];
if (_id isEqualTo "" || {isNull _wreck} || {!(_wreck isKindOf "Air")}) exitWith {false};
if (_side isEqualTo sideUnknown && {_sourceAssetId isNotEqualTo ""}) then {
    private _airAssets = missionNamespace getVariable ["rav_air_assets", createHashMap];
    _side = (_airAssets getOrDefault [_sourceAssetId, createHashMap]) getOrDefault ["side", sideUnknown];
};
if !(_side in [west, east, resistance]) exitWith {false};
if (alive _wreck && {damage _wreck < 0.85}) exitWith {false};

private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
private _existing = _wrecks getOrDefault [_id, createHashMap];
if (count _existing > 0 && {(_existing getOrDefault ["status", ""]) in ["AVAILABLE", "ASSIGNED", "TOWING", "SALVAGED"]}) exitWith {false};
private _record = createHashMapFromArray [
    ["id", _id], ["wreck", _wreck], ["side", _side],
    ["class", typeOf _wreck], ["sourceAssetId", _sourceAssetId],
    ["position", getPosATL _wreck], ["damage", damage _wreck],
    ["status", "AVAILABLE"], ["registeredAt", diag_tickTime]
];
_wrecks set [_id, _record];
_wreck setVariable ["rav_aircraft_wreck_id", _id, true];
missionNamespace setVariable ["rav_aircraft_wrecks", _wrecks];

if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
    [_id, "AIRCRAFT_WRECK", _wreck, true, [_sourceAssetId, _record getOrDefault ["status", "AVAILABLE"]], _side] call rav_fnc_registerPersistentAsset;
};
true
