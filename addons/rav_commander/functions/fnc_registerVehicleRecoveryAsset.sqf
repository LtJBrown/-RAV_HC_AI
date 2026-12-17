/*
    Register an existing AI-driven land recovery vehicle.
    The recovery platform must use CarX or TankX simulation and have an AI driver.

    [_id, _vehicle, _priority, _ropeLength] call rav_fnc_registerVehicleRecoveryAsset
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_vehicle", objNull, [objNull]],
    ["_priority", 50, [0]],
    ["_ropeLength", 8, [0]]
];
if (_id isEqualTo "" || {isNull _vehicle} || {!alive _vehicle} || {!local _vehicle}) exitWith {false};
private _simulation = toLower getText (configFile >> "CfgVehicles" >> typeOf _vehicle >> "simulation");
if !(_simulation in ["carx", "tankx"]) exitWith {false};
private _driver = driver _vehicle;
if (isNull _driver || {!alive _driver} || {isPlayer _driver} || {!local _driver} || {vehicle _driver isNotEqualTo _vehicle}) exitWith {false};
if (!canMove _vehicle || {fuel _vehicle < 0.15} || {damage _vehicle >= 0.75}) exitWith {false};
private _group = group _driver;
if (isNull _group || {!local _group} || {{isPlayer _x} count units _group > 0}) exitWith {false};
private _side = side _group;
if !(_side in [west, east, resistance]) exitWith {false};
if (_group getVariable ["rav_is_combat_asset", false] || {_group getVariable ["rav_is_reserve", false]}) exitWith {false};

private _combatAssets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
if ((keys _combatAssets) findIf {((_combatAssets get _x) getOrDefault ["group", grpNull]) isEqualTo _group} >= 0) exitWith {false};
private _transportAssets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
if ((keys _transportAssets) findIf {
    private _record = _transportAssets get _x;
    (_record getOrDefault ["vehicle", objNull]) isEqualTo _vehicle ||
    {(_record getOrDefault ["crewGroup", grpNull]) isEqualTo _group}
} >= 0) exitWith {false};

private _pool = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
if (count _pool >= 16 || {count (_pool getOrDefault [_id, createHashMap]) > 0}) exitWith {false};
if ((keys _pool) findIf {((_pool get _x) getOrDefault ["vehicle", objNull]) isEqualTo _vehicle} >= 0) exitWith {false};

private _originalWaypoint = currentWaypoint _group;
_pool set [_id, createHashMapFromArray [
    ["id", _id], ["vehicle", _vehicle], ["group", _group], ["side", _side],
    ["simulation", _simulation], ["priority", (_priority max 0) min 100],
    ["ropeLength", (_ropeLength max 4) min 20], ["status", "AVAILABLE"],
    ["registeredAt", diag_tickTime], ["originalWaypoint", _originalWaypoint],
    ["originalPosture", [combatBehaviour _group, combatMode _group, speedMode _group, formation _group]],
    ["targetAssetId", ""], ["targetVehicle", objNull], ["rope", objNull]
]];
_vehicle setVariable ["rav_vehicle_recovery_registered", true, true];
_vehicle setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true];
_group setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true];
missionNamespace setVariable ["rav_vehicle_recovery_assets", _pool];
true
