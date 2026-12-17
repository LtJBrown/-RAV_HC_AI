/*
    Builds a config-driven weapon/platform profile for one existing vehicle.

    Inspects actual occupied crew seats, local turret ownership, weapons per
    turret, loaded turret magazines, CfgMagazines -> CfgAmmo links, and the
    ammo AI usage/lock fields. It does not issue AI or weapon commands.

    [_vehicle] call rav_fnc_analyzeCombatPlatform
    Returns a HashMap. Unknown/custom ammo remains explicitly unclassified.
*/
if (!isServer) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]
};
params [["_vehicle", objNull, [objNull]]];

private _result = createHashMapFromArray [
    ["valid", false], ["reason", "INVALID_VEHICLE"],
    ["vehicle", _vehicle], ["vehicleClass", ""], ["displayName", ""],
    ["turretProfiles", []], ["weaponOperator", objNull], ["operatorTurretPath", []],
    ["operatorRole", ""], ["operatorWeapons", []], ["operatorAmmoProfiles", []],
    ["weaponCount", 0], ["loadedMagazineCount", 0], ["loadedRounds", 0],
    ["operatorLoadedMagazineCount", 0], ["operatorLoadedRounds", 0],
    ["hasWeapons", false], ["hasAmmo", false], ["hasUsableOperator", false],
    ["ammoUsageFlagsKnown", false], ["unknownAmmoProfiles", 0],
    ["canEngageInfantry", false], ["canEngageVehicles", false],
    ["canEngageArmor", false], ["canEngageAir", false],
    ["analyzedAt", diag_tickTime]
];
if (isNull _vehicle) exitWith {_result};
if (!alive _vehicle) exitWith {_result set ["reason", "VEHICLE_DESTROYED"]; _result};
if (!local _vehicle) exitWith {_result set ["reason", "VEHICLE_NOT_LOCAL"]; _result};

private _vehicleClass = typeOf _vehicle;
_result set ["vehicleClass", _vehicleClass];
_result set ["displayName", getText (configFile >> "CfgVehicles" >> _vehicleClass >> "displayName")];

// Driver/pilot weapons use turret path [-1]; allTurrets returns other turret paths.
private _turretPaths = [[-1]] + (allTurrets _vehicle);
private _crewRows = fullCrew _vehicle;
private _allMagazineRows = magazinesAllTurrets [_vehicle, true];
private _turretProfiles = [];
private _globalWeaponCount = 0;
private _globalMagazineCount = 0;
private _globalRounds = 0;
private _globalUnknownAmmo = 0;
private _bestOperator = objNull;
private _bestOperatorPath = [];
private _bestOperatorRole = "";
private _bestOperatorWeapons = [];
private _bestOperatorAmmo = [];
private _bestOperatorScore = -1e10;

{
    private _turretPath = _x;
    private _weapons = _vehicle weaponsTurret _turretPath;
    private _magazineRows = _allMagazineRows select {
        count _x >= 3 && {(_x select 1) isEqualTo _turretPath}
    };
    private _ammoProfiles = [];
    private _rounds = 0;
    private _loadedMagazineCount = 0;
    private _unknownAmmo = 0;
    private _flagsKnownForAll = true;
    private _canInfantry = false;
    private _canVehicles = false;
    private _canArmor = false;
    private _canAir = false;

    {
        private _magazineClass = _x param [0, "", [""]];
        private _ammoCount = _x param [2, 0, [0]];
        if (_ammoCount > 0 && {_magazineClass isNotEqualTo ""}) then {
            private _magazineConfig = configFile >> "CfgMagazines" >> _magazineClass;
            if (isClass _magazineConfig) then {
                private _ammoClass = getText (_magazineConfig >> "ammo");
                private _ammoConfig = configFile >> "CfgAmmo" >> _ammoClass;
                private _usageFlagsValue = if (isClass _ammoConfig && {isNumber (_ammoConfig >> "aiAmmoUsageFlags")}) then {getNumber (_ammoConfig >> "aiAmmoUsageFlags")} else {0};
                // A zero/default value is treated as unclassified for mod compatibility.
                private _usageKnown = _usageFlagsValue > 0;
                private _usageFlags = if (_usageKnown) then {_usageFlagsValue} else {0};
                private _airLock = if (isClass _ammoConfig) then {getNumber (_ammoConfig >> "airLock")} else {0};
                private _irLock = if (isClass _ammoConfig) then {getNumber (_ammoConfig >> "irLock") > 0} else {false};
                private _laserLock = if (isClass _ammoConfig) then {getNumber (_ammoConfig >> "laserLock") > 0} else {false};
                private _hit = if (isClass _ammoConfig) then {getNumber (_ammoConfig >> "hit")} else {0};
                private _indirectHit = if (isClass _ammoConfig) then {getNumber (_ammoConfig >> "indirectHit")} else {0};
                private _infantry = (_usageFlags bitAnd 64) > 0;
                private _vehicles = (_usageFlags bitAnd 128) > 0;
                private _air = (_usageFlags bitAnd 256) > 0 || {_airLock > 0} || {_irLock} || {_laserLock};
                private _armor = (_usageFlags bitAnd 512) > 0;
                private _ammoProfile = createHashMapFromArray [
                    ["magazineClass", _magazineClass], ["ammoClass", _ammoClass],
                    ["rounds", _ammoCount], ["usageFlagsKnown", _usageKnown],
                    ["aiAmmoUsageFlags", _usageFlags], ["airLock", _airLock],
                    ["irLock", _irLock], ["laserLock", _laserLock],
                    ["hit", _hit], ["indirectHit", _indirectHit],
                    ["antiInfantry", _infantry], ["antiVehicle", _vehicles],
                    ["antiArmor", _armor], ["antiAir", _air]
                ];
                _ammoProfiles pushBack _ammoProfile;
                _rounds = _rounds + _ammoCount;
                _loadedMagazineCount = _loadedMagazineCount + 1;
                if (_usageKnown) then {
                    _canInfantry = _canInfantry || _infantry;
                    _canVehicles = _canVehicles || _vehicles || {_armor};
                    _canArmor = _canArmor || _armor;
                    _canAir = _canAir || _air;
                } else {
                    _unknownAmmo = _unknownAmmo + 1;
                    _flagsKnownForAll = false;
                };
            } else {
                _unknownAmmo = _unknownAmmo + 1;
                _flagsKnownForAll = false;
            };
        };
    } forEach _magazineRows;

    private _turretLocal = _vehicle turretLocal _turretPath;
    private _candidateOperators = _crewRows select {
        private _unit = _x param [0, objNull];
        private _role = toLower (_x param [1, "", [""]]);
        private _path = _x param [3, []];
        private _effectivePath = if (_role isEqualTo "driver") then {[-1]} else {_path};
        !isNull _unit && {alive _unit} && {!isPlayer _unit} && {local _unit} &&
        {vehicle _unit isEqualTo _vehicle} && {_effectivePath isEqualTo _turretPath} &&
        {_role in ["gunner", "commander", "driver", "turret"]}
    };
    private _operator = objNull;
    private _operatorRole = "";
    private _operatorScore = -1e10;
    {
        private _unit = _x param [0, objNull];
        private _role = toLower (_x param [1, "", [""]]);
        private _roleScore = switch (_role) do {
            case "gunner": {100};
            case "commander": {80};
            case "driver": {60};
            default {40};
        };
        private _score = _roleScore + (if (count _weapons > 0) then {20} else {0})
            + (if (_rounds > 0) then {20} else {0})
            + (if (_turretLocal) then {10} else {0});
        if (_score > _operatorScore) then {
            _operatorScore = _score;
            _operator = _unit;
            _operatorRole = _role;
        };
    } forEach _candidateOperators;

    private _turretProfile = createHashMapFromArray [
        ["turretPath", +_turretPath], ["turretLocal", _turretLocal],
        ["weapons", +_weapons], ["weaponCount", count _weapons],
        ["ammoProfiles", _ammoProfiles], ["loadedMagazineCount", _loadedMagazineCount],
        ["loadedRounds", _rounds], ["unknownAmmoProfiles", _unknownAmmo],
        ["ammoUsageFlagsKnownForAll", _flagsKnownForAll && {_loadedMagazineCount > 0}],
        ["operator", _operator], ["operatorRole", _operatorRole],
        ["hasUsableOperator", !isNull _operator && {_turretLocal} && {count _weapons > 0} && {_rounds > 0}],
        ["canEngageInfantry", _canInfantry], ["canEngageVehicles", _canVehicles],
        ["canEngageArmor", _canArmor], ["canEngageAir", _canAir]
    ];
    _turretProfiles pushBack _turretProfile;

    _globalWeaponCount = _globalWeaponCount + count _weapons;
    _globalMagazineCount = _globalMagazineCount + _loadedMagazineCount;
    _globalRounds = _globalRounds + _rounds;
    _globalUnknownAmmo = _globalUnknownAmmo + _unknownAmmo;

    if (!isNull _operator && {_turretLocal} && {count _weapons > 0} && {_rounds > 0} && {_operatorScore > _bestOperatorScore}) then {
        _bestOperatorScore = _operatorScore;
        _bestOperator = _operator;
        _bestOperatorPath = +_turretPath;
        _bestOperatorRole = _operatorRole;
        _bestOperatorWeapons = +_weapons;
        _bestOperatorAmmo = +_ammoProfiles;
        _result set ["operatorLoadedMagazineCount", _loadedMagazineCount];
        _result set ["operatorLoadedRounds", _rounds];
        _result set ["canEngageInfantry", _canInfantry];
        _result set ["canEngageVehicles", _canVehicles];
        _result set ["canEngageArmor", _canArmor];
        _result set ["canEngageAir", _canAir];
        _result set ["ammoUsageFlagsKnown", _flagsKnownForAll && {_loadedMagazineCount > 0}];
    };
} forEach _turretPaths;

_result set ["turretProfiles", _turretProfiles];
_result set ["weaponCount", _globalWeaponCount];
_result set ["loadedMagazineCount", _globalMagazineCount];
_result set ["loadedRounds", _globalRounds];
_result set ["hasWeapons", _globalWeaponCount > 0];
_result set ["hasAmmo", _globalRounds > 0];
_result set ["unknownAmmoProfiles", _globalUnknownAmmo];
_result set ["weaponOperator", _bestOperator];
_result set ["operatorTurretPath", _bestOperatorPath];
_result set ["operatorRole", _bestOperatorRole];
_result set ["operatorWeapons", _bestOperatorWeapons];
_result set ["operatorAmmoProfiles", _bestOperatorAmmo];
_result set ["hasUsableOperator", !isNull _bestOperator];
_result set ["valid", true];
_result set ["reason", if (_globalWeaponCount > 0) then {"PROFILED"} else {"NO_TURRET_WEAPONS"}];
_result
