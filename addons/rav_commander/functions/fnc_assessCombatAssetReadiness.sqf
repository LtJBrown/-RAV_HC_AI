/*
    Assesses deployment and role-specific engagement readiness for one asset.

    The platform analyzer returns per-turret profiles. RAV now selects the
    turret with known compatible ammunition for the asset role, falling back
    to unclassified modded ammunition only when no known-compatible turret is
    available. This avoids choosing a gunner simply because that turret has
    more rounds while another turret has the required weapon/ammo capability.

    [_assetRecord] call rav_fnc_assessCombatAssetReadiness
    Read-only: no movement, firing, or inventory commands are issued.
*/
if (!isServer) exitWith {
    createHashMapFromArray [["canDeploy", false], ["canEngage", false], ["reason", "SERVER_ONLY"]]
};
params [["_asset", createHashMap, [createHashMap]]];

private _result = createHashMapFromArray [
    ["assetId", _asset getOrDefault ["id", ""]],
    ["canDeploy", false], ["canEngage", false], ["reason", "INVALID_ASSET"],
    ["group", grpNull], ["vehicle", objNull], ["weaponOperator", objNull],
    ["operatorTurretPath", []], ["operatorRole", ""],
    ["platformProfile", createHashMap], ["turretSelection", createHashMap],
    ["targetCategory", ""], ["ammoCompatibility", "NONE"],
    ["compatibleRounds", 0], ["unknownRounds", 0], ["reserveEligibleRounds", 0],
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

private _assetRole = toUpper (_asset getOrDefault ["role", "GENERAL"]);
private _preferredCategory = switch (_assetRole) do {
    case "ANTI_AIR": {"AIR"};
    case "ANTI_ARMOR": {"ARMORED"};
    case "ARMOR": {"GROUND_VEHICLE"};
    case "MECHANIZED": {""};
    default {""};
};
private _bestScore = -1e10;
private _bestVehicle = objNull;
private _bestProfile = createHashMap;
private _bestSelection = createHashMap;
private _bestCrewCount = 0;
private _bestFuel = 0;
private _bestDamage = 1;
private _bestCanEngage = false;
private _bestReason = "NO_LOCAL_OPERATIONAL_CREWED_VEHICLE";

{
    private _vehicle = _x;
    private _crew = crew _vehicle;
    private _localCrew = _crew select {alive _x && {!isPlayer _x} && {local _x}};
    private _fuel = fuel _vehicle;
    private _damage = damage _vehicle;
    private _profile = [_vehicle] call rav_fnc_analyzeCombatPlatform;
    private _selection = [_profile, _assetRole, _preferredCategory] call rav_fnc_selectCombatTurret;
    private _operator = _selection getOrDefault ["operator", objNull];
    private _operatorRounds = _selection getOrDefault ["loadedRounds", 0];
    private _weapons = _selection getOrDefault ["weapons", []];
    private _operatorUsable = _selection getOrDefault ["canEngage", false]
        && {!isNull _operator} && {alive _operator} && {!isPlayer _operator}
        && {local _operator} && {vehicle _operator isEqualTo _vehicle};
    private _canDeployVehicle = count _localCrew > 0 && {_fuel >= 0.04} && {_damage < 0.95};
    private _canEngageVehicle = _canDeployVehicle && {_operatorUsable}
        && {count _weapons > 0} && {_operatorRounds > 0}
        && {_fuel >= 0.08} && {_damage < 0.85};

    private _score = (count _localCrew * 10) + (_fuel * 5) - (_damage * 20)
        + ((_selection getOrDefault ["compatibleRounds", 0]) min 500) * 0.08
        + ((_selection getOrDefault ["unknownRounds", 0]) min 500) * 0.01
        + (if (_operatorUsable) then {12} else {0});
    if (_canDeployVehicle && {_score > _bestScore}) then {
        _bestScore = _score;
        _bestVehicle = _vehicle;
        _bestProfile = _profile;
        _bestSelection = _selection;
        _bestCrewCount = count _localCrew;
        _bestFuel = _fuel;
        _bestDamage = _damage;
        _bestCanEngage = _canEngageVehicle;
        _bestReason = if (!_operatorUsable) then {
            if ((_profile getOrDefault ["weaponCount", 0]) isEqualTo 0) then {"NO_TURRET_WEAPON"} else {
                if ((_profile getOrDefault ["loadedRounds", 0]) <= 0) then {"NO_AMMUNITION"} else {
                    if !(_profile getOrDefault ["hasUsableOperator", false]) then {"NO_LOCAL_WEAPON_OPERATOR"} else {"NO_ROLE_COMPATIBLE_TURRET"}
                }
            }
        } else {
            if (_fuel < 0.08 || {_damage >= 0.85}) then {"LIMITED_MOBILITY_OR_DAMAGE"} else {
                if ((_selection getOrDefault ["ammoCompatibility", ""]) isEqualTo "UNKNOWN_FALLBACK") then {"READY_AMMO_PROFILE_UNKNOWN"} else {"READY"}
            }
        };
    };
} forEach _liveVehicles;

if (isNull _bestVehicle) exitWith {_result set ["reason", _bestReason]; _result};
_result set ["vehicle", _bestVehicle];
_result set ["weaponOperator", _bestSelection getOrDefault ["operator", objNull]];
_result set ["operatorTurretPath", +(_bestSelection getOrDefault ["turretPath", []])];
_result set ["operatorRole", _bestSelection getOrDefault ["operatorRole", ""]];
_result set ["platformProfile", _bestProfile];
_result set ["turretSelection", _bestSelection];
_result set ["targetCategory", _preferredCategory];
_result set ["ammoCompatibility", _bestSelection getOrDefault ["ammoCompatibility", "NONE"]];
_result set ["compatibleRounds", _bestSelection getOrDefault ["compatibleRounds", 0]];
_result set ["unknownRounds", _bestSelection getOrDefault ["unknownRounds", 0]];
_result set ["reserveEligibleRounds", _bestSelection getOrDefault ["reserveEligibleRounds", 0]];
_result set ["livingCrew", _bestCrewCount];
_result set ["fuel", _bestFuel];
_result set ["damage", _bestDamage];
_result set ["hasAmmo", (_bestSelection getOrDefault ["loadedRounds", 0]) > 0];
_result set ["vehicleHasAmmo", _bestProfile getOrDefault ["hasAmmo", false]];
_result set ["operatorLoadedRounds", _bestSelection getOrDefault ["loadedRounds", 0]];
_result set ["hasWeapons", count (_bestSelection getOrDefault ["weapons", []]) > 0];
_result set ["canDeploy", true];
_result set ["canEngage", _bestCanEngage];
_result set ["reason", _bestReason];
_result
