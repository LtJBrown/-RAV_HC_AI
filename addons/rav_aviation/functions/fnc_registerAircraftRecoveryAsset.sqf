/*
    Register an existing AI-driven ground recovery vehicle.
    [_id, _vehicle, _homePosition, _towOffset, _priority] call rav_fnc_registerAircraftRecoveryAsset
    The offset is measured in the recovery vehicle's model space and can be
    tuned per modded recovery truck / trailer.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_vehicle", objNull, [objNull]],
    ["_homePosition", [], [[]]],
    ["_towOffset", [0, -5, 1.5], [[]]],
    ["_priority", 50, [0]]
];
if (_id isEqualTo "" || {isNull _vehicle} || {!alive _vehicle} || {!local _vehicle}) exitWith {false};
if !(_vehicle isKindOf "LandVehicle") exitWith {false};
private _driver = driver _vehicle;
if (isNull _driver || {!alive _driver} || {isPlayer _driver} || {!local _driver}) exitWith {false};
private _group = group _driver;
if (isNull _group || {!local _group} || {({isPlayer _x} count units _group) > 0}) exitWith {false};
private _side = side _group;
if !(_side in [west, east, resistance]) exitWith {false};
if (count _homePosition < 2) then {_homePosition = getPosATL _vehicle;};
if (count _towOffset < 3) then {_towOffset = [0, -5, 1.5];};

private _assets = missionNamespace getVariable ["rav_air_recovery_assets", createHashMap];
if (count (_assets getOrDefault [_id, createHashMap]) > 0) exitWith {false};
if ((keys _assets) findIf {((_assets get _x) getOrDefault ["vehicle", objNull]) isEqualTo _vehicle} >= 0) exitWith {false};
_assets set [_id, createHashMapFromArray [
    ["id", _id], ["vehicle", _vehicle], ["group", _group], ["side", _side],
    ["homePosition", +_homePosition], ["towOffset", +_towOffset],
    ["priority", (_priority max 0) min 100], ["status", "AVAILABLE"],
    ["missionId", ""], ["registeredAt", diag_tickTime]
]];
_vehicle setVariable ["rav_air_recovery_asset_id", _id, true];
missionNamespace setVariable ["rav_air_recovery_assets", _assets];
if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
    [_id, "RECOVERY", _vehicle, true, [_homePosition, _towOffset, _priority]] call rav_fnc_registerPersistentAsset;
};
true
