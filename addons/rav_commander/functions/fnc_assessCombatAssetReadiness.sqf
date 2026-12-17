/*
    Assesses deployment and direct-fire readiness for a registered support asset.

    Uses rav_fnc_analyzeCombatPlatform to identify a real local weapon operator,
    turret ownership, loaded magazines, rounds, and ammo-config target flags.
    Known role-incompatible ammo blocks direct fire. Modded ammo with missing
    aiAmmoUsageFlags is retained as UNKNOWN rather than rejected by class name.

    [_assetRecord] call rav_fnc_assessCombatAssetReadiness
    This is read-only and issues no movement or weapon commands.
*/
if (!isServer) exitWith {
    createHashMapFromArray [["canDeploy", false], ["canEngage", false], ["reason", "SERVER_ONLY"]]
};
params [["_asset", createHashMap, [createHashMap]]];

private _result = createHashMapFromArray [
    ["assetId", _asset getOrDefault ["id", ""]],
    ["canDeploy", false], ["canEngage", false], ["reason", "INVALID_ASSET"],
    ["group", grpNull], ["vehicle", objNull], ["weaponOperator", objNull],
    ["operatorTurretPath", []], ["operatorRole", ""], ["platformProfile", createHashMap],
    ["livingGroupUnits", 0], ["livingCrew", 0], ["fuel", 0], ["damage", 1],
    ["hasAmmo", false], ["vehicleHasAmmo", false], ["operatorLoadedRounds", 0],
    ["hasWeapons", false], ["checkedAt", diag_tickTime]
];
if (count _asset isEqualTo 0) exitWith {_result};

private _group = _asset getOrDefault ["group", grpNull];
_result set ["group", _group];
if (isNull _group) exitWith {_result set ["reason", "NULL_GROUP"]; _result};
if (!local _group) exitWith {_result set ["reason", "GROUP_NOT_LOCAL"]; _result};
private _livingGroupUnits = {alive _x} count units _group;
_result set ["livingGroupUnits", _livingGroupUnits];
if (_livingGroupUnits isEqualTo 0) exitWith {_result set ["reason", "NO_LIVING_UNITS"]; _result};
if ({isPlayer _x} count units _group > 0) exitWith {_result set ["reason", "PLAYER_GROUP"]; _result};

private _requiresVehicle = _asset getOrDefault ["requiresVehicle", false];
private _registeredVehicles = _asset getOrDefault ["vehicles", []];
private _liveVehicles = _registeredVehicles select {!isNull _x && {alive _x} && {local _x}};
if (!_requiresVehicle && {count _registeredVehicles isEqualTo 0}) exitWith {
    _result set ["canDeploy", true];
    _result set ["reason", "NON_VEHICLE_ASSET_NO_DIRECT_FIRE_PLATFORM"];
    _result
};
if (_requiresVehicle && {count _liveVehicles isEqualTo 0}) exitWith {
    _result set ["reason", "NO_LOCAL_OPERATIONAL_VEHICLE"];
    _result
};

private _bestScore = -1e10;
private _bestVehicle = objNull;
private _bestProfile = createHashMap;
private _bestOperator = objNull;
private _bestCrewCount = 0;
private _bestFuel = 0;
private _bestDamage = 1;
private _bestCanEngage = false;
private _bestReason = "NO_LOCAL_OPERATIONAL_CREWED_VEHICLE";
private _assetRole = toUpper (_asset getOrDefault ["role", "GENERAL"]);

{
    private _vehicle = _x;
    private _crew = crew _vehicle;
    private _localCrew = _crew select {alive _x && {!isPlayer _x} && {local _x}};
    private _fuel = fuel _vehicle;
    private _damage = damage _vehicle;
    private _profile = [_vehicle] call rav_fnc_analyzeCombatPlatform;
    private _operator = _profile getOrDefault ["weaponOperator", objNull];
    private _operatorAmmoRounds = _profile getOrDefault ["operatorLoadedRounds", 0];
    private _hasAmmo = _operatorAmmoRounds > 0;
    private _hasWeapons = count (_profile getOrDefault ["operatorWeapons", []]) > 0;
    private _operatorUsable = !isNull _operator && {alive _operator} && {!isPlayer _operator}
        && {local _operator} && {vehicle _operator isEqualTo _vehicle}
        && {_profile getOrDefault ["hasUsableOperator", false]};
    private _canDeployVehicle = count _localCrew > 0 && {_fuel >= 0.04} && {_damage < 0.95};
    private _canEngageVehicle = _canDeployVehicle && {_operatorUsable} && {_hasWeapons}
        && {_hasAmmo} && {_fuel >= 0.08} && {_damage < 0.85};

    private _flagsKnown = _profile getOrDefault ["ammoUsageFlagsKnown", false];
    private _roleCompatible = true;
    if (_flagsKnown) then {
        _roleCompatible = switch (_assetRole) do {
            case "ANTI_AIR": {_profile getOrDefault ["canEngageAir", false]};
            case "ANTI_ARMOR": {_profile getOrDefault ["canEngageArmor", false]};
            case "ARMOR": {_profile getOrDefault ["canEngageVehicles", false] || {_profile getOrDefault ["canEngageArmor", false]}};
            case "MECHANIZED": {_profile getOrDefault ["canEngageInfantry", false] || {_profile getOrDefault ["canEngageVehicles", false] || {_profile getOrDefault ["canEngageArmor", false]}}};
            default {_hasWeapons && {_hasAmmo}};
        };
    };
    _canEngageVehicle = _canEngageVehicle && {_roleCompatible};

    private _score = (count _localCrew * 10) + (_fuel * 5) - (_damage * 20)
        + (if (_hasAmmo) then {8} else {0}) + (if (_operatorUsable) then {8} else {0})
        + (if (_roleCompatible) then {5} else {0});
    if (_canDeployVehicle && {_score > _bestScore}) then {
        _bestScore = _score;
        _bestVehicle = _vehicle;
        _bestProfile = _profile;
        _bestOperator = if (_operatorUsable) then {_operator} else {objNull};
        _bestCrewCount = count _localCrew;
        _bestFuel = _fuel;
        _bestDamage = _damage;
        _bestCanEngage = _canEngageVehicle;
        _bestReason = if (!_operatorUsable) then {
            if ((_profile getOrDefault ["weaponCount", 0]) isEqualTo 0) then {"NO_TURRET_WEAPON"} else {
                if !(_profile getOrDefault ["hasAmmo", false]) then {"NO_AMMUNITION"} else {"NO_LOCAL_AMMO_LOADED_OPERATOR_TURRET"}
            }
        } else {
            if (!_hasWeapons) then {"NO_TURRET_WEAPON"} else {
                if (!_hasAmmo) then {"NO_AMMUNITION"} else {
                    if (!_roleCompatible) then {"NO_ROLE_COMPATIBLE_AMMO"} else {
                        if (_fuel < 0.08 || {_damage >= 0.85}) then {"LIMITED_MOBILITY_OR_DAMAGE"} else {
                            if (!_flagsKnown) then {"READY_AMMO_PROFILE_UNKNOWN"} else {"READY"}
                        }
                    }
                }
            }
        };
    };
} forEach _liveVehicles;

if (isNull _bestVehicle) exitWith {_result set ["reason", _bestReason]; _result};
_result set ["vehicle", _bestVehicle];
_result set ["weaponOperator", _bestOperator];
_result set ["operatorTurretPath", _bestProfile getOrDefault ["operatorTurretPath", []]];
_result set ["operatorRole", _bestProfile getOrDefault ["operatorRole", ""]];
_result set ["platformProfile", _bestProfile];
_result set ["livingCrew", _bestCrewCount];
_result set ["fuel", _bestFuel];
_result set ["damage", _bestDamage];
_result set ["hasAmmo", (_bestProfile getOrDefault ["operatorLoadedRounds", 0]) > 0];
_result set ["vehicleHasAmmo", _bestProfile getOrDefault ["hasAmmo", false]];
_result set ["operatorLoadedRounds", _bestProfile getOrDefault ["operatorLoadedRounds", 0]];
_result set ["hasWeapons", count (_bestProfile getOrDefault ["operatorWeapons", []]) > 0];
_result set ["canDeploy", true];
_result set ["canEngage", _bestCanEngage];
_result set ["reason", _bestReason];
_result
