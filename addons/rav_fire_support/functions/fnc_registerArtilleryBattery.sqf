/*
    Register an existing server-local artillery platform.
    [_id, _gun, _priority, _minimumReserve, _maxRange] call rav_fnc_registerArtilleryBattery
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_gun", objNull, [objNull]],
    ["_priority", 50, [0]],
    ["_minimumReserve", 2, [0]],
    ["_maxRange", 20000, [0]]
];
if (_id isEqualTo "" || {isNull _gun} || {!alive _gun} || {!local _gun}) exitWith {false};
if !(_gun isKindOf "LandVehicle" || {_gun isKindOf "StaticWeapon"}) exitWith {false};
private _crew = (crew _gun) select {alive _x && {!isPlayer _x}};
if (count _crew isEqualTo 0) exitWith {false};
private _side = side group (_crew select 0);
if !(_side in [west, east, resistance]) exitWith {false};
private _ammoTypes = getArtilleryAmmo [_gun];
if (count _ammoTypes isEqualTo 0) exitWith {false};

private _batteries = missionNamespace getVariable ["rav_artillery_batteries", createHashMap];
if (count (_batteries getOrDefault [_id, createHashMap]) > 0) exitWith {false};
if ((keys _batteries) findIf {
    ((_batteries get _x) getOrDefault ["gun", objNull]) isEqualTo _gun
} >= 0) exitWith {false};

_batteries set [_id, createHashMapFromArray [
    ["id", _id],
    ["gun", _gun],
    ["side", _side],
    ["crew", +_crew],
    ["priority", (_priority max 0) min 100],
    ["minimumReserve", floor (_minimumReserve max 0)],
    ["maxRange", (_maxRange max 500) min 40000],
    ["ammoTypes", +_ammoTypes],
    ["status", "AVAILABLE"],
    ["missionId", ""],
    ["busyUntil", 0],
    ["registeredAt", diag_tickTime],
    ["lastMissionAt", 0],
    ["missionsCompleted", 0],
    ["roundsExpended", 0]
]];
_gun setVariable ["rav_artillery_battery_id", _id, true];
_gun setVariable ["rav_artillery_battery_side", _side, true];
missionNamespace setVariable ["rav_artillery_batteries", _batteries];
if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
    [_id, "ARTILLERY", _gun, true, [_priority, _minimumReserve, _maxRange]] call rav_fnc_registerPersistentAsset;
};
true
