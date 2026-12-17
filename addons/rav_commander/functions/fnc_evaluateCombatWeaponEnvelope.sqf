/*
    Evaluates a selected turret's loaded compatible ammunition against each
    weapon muzzle's configured AI range-preference envelope.

    `compatibleMagazines [weapon, muzzle]` is used so direct magazines and
    CfgMagazineWells compatibility are resolved by the Arma engine. Range
    properties are read from each muzzle's configured firing modes.

    CfgWeapons min/mid/max range values express AI engagement preferences,
    not ballistic or hit-probability guarantees. If modded weapon/muzzle config
    is incomplete, the caller's bounded role range is retained as an explicitly
    uncertain fallback. This function does not force a weapon or muzzle switch.

    [_turretSelection, _targetCategory, _distance, _fallbackMaxRange]
        call rav_fnc_evaluateCombatWeaponEnvelope
*/
if (!isServer) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"], ["inEnvelope", false]]
};
params [
    ["_turretSelection", createHashMap, [createHashMap]],
    ["_targetCategory", "", [""]],
    ["_distance", 0, [0]],
    ["_fallbackMaxRange", 1500, [0]]
];
_targetCategory = toUpper _targetCategory;
_fallbackMaxRange = (_fallbackMaxRange max 250) min 10000;
_distance = _distance max 0;

private _result = createHashMapFromArray [
    ["valid", false], ["inEnvelope", false], ["rangeKnown", false],
    ["reason", "INVALID_TURRET_SELECTION"], ["weaponClass", ""],
    ["muzzleName", ""], ["modeName", ""], ["magazineClass", ""],
    ["minRange", 0], ["midRange", 0], ["maxRange", _fallbackMaxRange],
    ["rangePreference", 0], ["targetCategory", _targetCategory],
    ["distance", _distance], ["checkedWeapons", 0], ["checkedMuzzles", 0],
    ["checkedModes", 0], ["checkedAt", diag_tickTime]
];
if !(_turretSelection getOrDefault ["canEngage", false]) exitWith {_result};
private _weapons = _turretSelection getOrDefault ["weapons", []];
private _ammoProfiles = _turretSelection getOrDefault ["ammoProfiles", []];
if !(_weapons isEqualType [] && {_ammoProfiles isEqualType []}) exitWith {_result};

private _bestScore = -1e10;
private _best = createHashMap;
private _hasPotentialWeapon = false;
private _hasCompatibleUnknownRangeWeapon = false;
private _hasKnownRange = false;
private _maxKnownRange = 0;

{
    private _weaponClass = _x;
    private _weaponConfig = configFile >> "CfgWeapons" >> _weaponClass;
    _result set ["checkedWeapons", (_result get "checkedWeapons") + 1];
    if (isClass _weaponConfig) then {
        private _muzzles = getArray (_weaponConfig >> "muzzles");
        if (count _muzzles isEqualTo 0) then {_muzzles = ["this"]};
        {
            private _muzzleName = _x;
            private _muzzleConfig = if (_muzzleName isEqualTo "this") then {_weaponConfig} else {_weaponConfig >> _muzzleName};
            if (isClass _muzzleConfig) then {
                _result set ["checkedMuzzles", (_result get "checkedMuzzles") + 1];
                private _compatibleMagazines = compatibleMagazines [_weaponClass, _muzzleName];
                private _loadedAmmo = _ammoProfiles select {
                    private _magazineClass = _x getOrDefault ["magazineClass", ""];
                    (_x getOrDefault ["rounds", 0]) > 0 &&
                    {_magazineClass isNotEqualTo ""} &&
                    {(toLowerANSI _magazineClass) in (_compatibleMagazines apply {toLowerANSI _x})}
                };

                if (count _loadedAmmo > 0) then {
                    _hasPotentialWeapon = true;
                    private _modes = getArray (_muzzleConfig >> "modes");
                    if (count _modes isEqualTo 0) then {_modes = ["this"]};
                    private _muzzleHasRange = false;
                    {
                        private _modeName = _x;
                        private _modeConfig = if (_modeName isEqualTo "this") then {_muzzleConfig} else {_muzzleConfig >> _modeName};
                        _result set ["checkedModes", (_result get "checkedModes") + 1];
                        private _hasMax = isNumber (_modeConfig >> "maxRange");
                        if (_hasMax) then {
                            _muzzleHasRange = true;
                            _hasKnownRange = true;
                            private _minRange = if (isNumber (_modeConfig >> "minRange")) then {getNumber (_modeConfig >> "minRange")} else {0};
                            private _midRange = if (isNumber (_modeConfig >> "midRange")) then {getNumber (_modeConfig >> "midRange")} else {(getNumber (_modeConfig >> "maxRange")) * 0.65};
                            private _maxRange = getNumber (_modeConfig >> "maxRange");
                            _maxKnownRange = _maxKnownRange max _maxRange;
                            private _minProb = if (isNumber (_modeConfig >> "minRangeProbab")) then {getNumber (_modeConfig >> "minRangeProbab")} else {0.5};
                            private _midProb = if (isNumber (_modeConfig >> "midRangeProbab")) then {getNumber (_modeConfig >> "midRangeProbab")} else {0.7};
                            private _maxProb = if (isNumber (_modeConfig >> "maxRangeProbab")) then {getNumber (_modeConfig >> "maxRangeProbab")} else {0.4};
                            _minProb = (_minProb max 0) min 1;
                            _midProb = (_midProb max 0) min 1;
                            _maxProb = (_maxProb max 0) min 1;

                            if (_maxRange > 0 && {_distance <= _maxRange}) then {
                                private _preference = _midProb;
                                if (_distance <= _minRange) then {
                                    _preference = _minProb;
                                } else {
                                    if (_distance <= _midRange && {_midRange > _minRange}) then {
                                        private _fraction = (((_distance - _minRange) / (_midRange - _minRange)) max 0) min 1;
                                        _preference = _minProb + ((_midProb - _minProb) * _fraction);
                                    } else {
                                        if (_maxRange > _midRange) then {
                                            private _fraction = (((_distance - _midRange) / (_maxRange - _midRange)) max 0) min 1;
                                            _preference = _midProb + ((_maxProb - _midProb) * _fraction);
                                        };
                                    };
                                };
                                private _magazineClass = (_loadedAmmo select 0) getOrDefault ["magazineClass", ""];
                                // Preference dominates; use actual weapon/muzzle identity for
                                // deterministic tie-breaking and diagnostics only.
                                private _score = (_preference * 100)
                                    + ((_maxRange min _fallbackMaxRange) / 10000)
                                    + ((count _loadedAmmo min 20) / 1000);
                                if (_score > _bestScore) then {
                                    _bestScore = _score;
                                    _best = createHashMapFromArray [
                                        ["weaponClass", _weaponClass], ["muzzleName", _muzzleName],
                                        ["modeName", _modeName], ["magazineClass", _magazineClass],
                                        ["minRange", _minRange], ["midRange", _midRange],
                                        ["maxRange", _maxRange], ["rangePreference", _preference]
                                    ];
                                };
                            };
                        };
                    } forEach _modes;
                    if (!_muzzleHasRange) then {
                        _hasCompatibleUnknownRangeWeapon = true;
                    };
                };
            };
        } forEach _muzzles;
    } else {
        // Keep an explicit compatibility fallback when a mod references a
        // weapon class not present in the current config view.
        if (count _ammoProfiles > 0) then {
            _hasPotentialWeapon = true;
            _hasCompatibleUnknownRangeWeapon = true;
        };
    };
} forEach _weapons;

if (count _best > 0) exitWith {
    _result set ["valid", true];
    _result set ["inEnvelope", true];
    _result set ["rangeKnown", true];
    _result set ["reason", "CONFIGURED_MUZZLE_WEAPON_ENVELOPE"];
    {
        _result set [_x, _best get _x];
    } forEach ["weaponClass", "muzzleName", "modeName", "magazineClass", "minRange", "midRange", "maxRange", "rangePreference"];
    _result
};

if (!_hasPotentialWeapon) exitWith {
    _result set ["reason", "NO_WEAPON_MUZZLE_COMPATIBLE_WITH_LOADED_AMMO"];
    _result
};

// If any loaded-ammo-compatible muzzle has incomplete range data, permit only
// the caller's bounded role envelope. Otherwise enforce the largest known
// weapon/mode maximum range.
private _effectiveFallbackRange = _fallbackMaxRange;
if (_hasKnownRange && {_maxKnownRange > 0} && {!_hasCompatibleUnknownRangeWeapon}) then {
    _effectiveFallbackRange = _effectiveFallbackRange min _maxKnownRange;
};
if (_distance > _effectiveFallbackRange) exitWith {
    _result set ["reason", if (_hasKnownRange && {!_hasCompatibleUnknownRangeWeapon}) then {"OUTSIDE_CONFIGURED_MUZZLE_RANGE"} else {"OUTSIDE_FALLBACK_ROLE_RANGE"}];
    _result set ["rangeKnown", _hasKnownRange && {!_hasCompatibleUnknownRangeWeapon}];
    _result set ["maxRange", _effectiveFallbackRange];
    _result
};
_result set ["valid", true];
_result set ["inEnvelope", true];
_result set ["reason", "MUZZLE_RANGE_CONFIG_UNKNOWN_FALLBACK"];
_result set ["rangePreference", 0.55];
_result
