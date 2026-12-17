/*
    Selects the best local weapon turret for a combat-support role/target.

    This function evaluates the per-turret profile produced by
    rav_fnc_analyzeCombatPlatform. It does not infer capability from classnames.
    Known compatible ammo is preferred; unclassified mod ammo is a lower-ranked
    fallback and is reported as uncertain. Known-incompatible ammo is never
    selected when there is no compatible or unclassified ammunition.

    [_platformProfile, _role, _targetCategory]
        call rav_fnc_selectCombatTurret

    _targetCategory may be INFANTRY, GROUND_VEHICLE, ARMORED, AIR, NAVAL, or "".
*/
if (!isServer) exitWith {createHashMapFromArray [["canEngage", false], ["reason", "SERVER_ONLY"]]};
params [
    ["_platformProfile", createHashMap, [createHashMap]],
    ["_role", "GENERAL", [""]],
    ["_targetCategory", "", [""]]
];
_role = toUpper _role;
_targetCategory = toUpper _targetCategory;

private _result = createHashMapFromArray [
    ["canEngage", false], ["reason", "NO_COMPATIBLE_TURRET"],
    ["turretProfile", createHashMap], ["turretPath", []],
    ["operator", objNull], ["operatorRole", ""],
    ["weapons", []], ["ammoProfiles", []],
    ["loadedRounds", 0], ["compatibleRounds", 0], ["unknownRounds", 0], ["reserveEligibleRounds", 0],
    ["ammoCompatibility", "NONE"], ["knownCompatible", false],
    ["targetCategory", _targetCategory], ["score", -1e10]
];
if !(_platformProfile getOrDefault ["valid", false]) exitWith {
    _result set ["reason", "INVALID_PLATFORM_PROFILE"];
    _result
};

private _turretProfiles = _platformProfile getOrDefault ["turretProfiles", []];
if !(_turretProfiles isEqualType []) exitWith {_result};
private _bestScore = -1e10;
private _best = createHashMap;

{
    private _turret = _x;
    private _operator = _turret getOrDefault ["operator", objNull];
    private _turretPath = _turret getOrDefault ["turretPath", []];
    private _weapons = _turret getOrDefault ["weapons", []];
    private _ammoProfiles = _turret getOrDefault ["ammoProfiles", []];
    private _loadedRounds = _turret getOrDefault ["loadedRounds", 0];
    private _turretLocal = _turret getOrDefault ["turretLocal", false];
    private _compatibleRounds = 0;
    private _unknownRounds = 0;
    private _knownRounds = 0;

    private _wanted = _targetCategory;
    if (_wanted isEqualTo "") then {
        _wanted = switch (_role) do {
            case "ANTI_AIR": {"AIR"};
            case "ANTI_ARMOR": {"ARMORED"};
            case "ARMOR": {"GROUND_VEHICLE"};
            case "MECHANIZED": {""};
            default {""};
        };
    };

    {
        private _ammo = _x;
        private _rounds = (_ammo getOrDefault ["rounds", 0]) max 0;
        private _known = _ammo getOrDefault ["usageFlagsKnown", false];
        if (_rounds > 0) then {
            if (!_known) then {
                _unknownRounds = _unknownRounds + _rounds;
            } else {
                _knownRounds = _knownRounds + _rounds;
                private _match = switch (_wanted) do {
                    case "AIR": {_ammo getOrDefault ["antiAir", false]};
                    case "ARMORED": {_ammo getOrDefault ["antiArmor", false] || {_ammo getOrDefault ["antiVehicle", false]}};
                    case "GROUND_VEHICLE": {_ammo getOrDefault ["antiVehicle", false] || {_ammo getOrDefault ["antiArmor", false]}};
                    case "INFANTRY": {_ammo getOrDefault ["antiInfantry", false] || {_ammo getOrDefault ["antiVehicle", false]}};
                    case "NAVAL": {_ammo getOrDefault ["antiVehicle", false] || {_ammo getOrDefault ["antiArmor", false]}};
                    default {
                        (_ammo getOrDefault ["antiInfantry", false]) ||
                        {_ammo getOrDefault ["antiVehicle", false]} ||
                        {_ammo getOrDefault ["antiArmor", false]} ||
                        {_ammo getOrDefault ["antiAir", false]}
                    };
                };
                if (_match) then {_compatibleRounds = _compatibleRounds + _rounds};
            };
        };
    } forEach _ammoProfiles;

    // When platform configs expose no ammo profiles at all, preserve a bounded
    // unknown-ammo fallback rather than treating loaded rounds as compatible.
    if (_loadedRounds > 0 && {count _ammoProfiles isEqualTo 0}) then {
        _unknownRounds = _loadedRounds;
    };

    private _operatorValid = !isNull _operator && {alive _operator} && {!isPlayer _operator} && {local _operator};
    private _weaponsValid = count _weapons > 0;
    private _knownCompatible = _compatibleRounds > 0;
    private _unknownFallback = !_knownCompatible && {_unknownRounds > 0};
    private _canSelect = _operatorValid && {_turretLocal} && {_weaponsValid} && {_loadedRounds > 0}
        && {_knownCompatible || {_unknownFallback}};

    if (_canSelect) then {
        private _operatorRole = toLower (_turret getOrDefault ["operatorRole", ""]);
        private _operatorBonus = switch (_operatorRole) do {
            case "gunner": {12};
            case "commander": {7};
            case "turret": {5};
            case "driver": {0};
            default {0};
        };
        private _ammoScore = if (_knownCompatible) then {100 + ((_compatibleRounds min 500) * 0.25)} else {(_unknownRounds min 500) * 0.05};
        private _score = _ammoScore + (count _weapons * 2) + _operatorBonus;
        if (_score > _bestScore) then {
            _bestScore = _score;
            _best = _turret;
            _result set ["compatibleRounds", _compatibleRounds];
            _result set ["unknownRounds", _unknownRounds];
            _result set ["loadedRounds", _loadedRounds];
            _result set ["reserveEligibleRounds", if (_knownCompatible) then {_compatibleRounds} else {_unknownRounds}];
            _result set ["ammoCompatibility", if (_knownCompatible) then {"KNOWN_COMPATIBLE"} else {"UNKNOWN_FALLBACK"}];
            _result set ["knownCompatible", _knownCompatible];
            _result set ["score", _score];
        };
    };
} forEach _turretProfiles;

if (count _best isEqualTo 0) exitWith {_result};
_result set ["canEngage", true];
_result set ["reason", if (_result get "knownCompatible") then {"KNOWN_COMPATIBLE_TURRET"} else {"UNKNOWN_AMMO_FALLBACK"}];
_result set ["turretProfile", _best];
_result set ["turretPath", +(_best getOrDefault ["turretPath", []])];
_result set ["operator", _best getOrDefault ["operator", objNull]];
_result set ["operatorRole", _best getOrDefault ["operatorRole", ""]];
_result set ["weapons", +(_best getOrDefault ["weapons", []])];
_result set ["ammoProfiles", +(_best getOrDefault ["ammoProfiles", []])];
_result
