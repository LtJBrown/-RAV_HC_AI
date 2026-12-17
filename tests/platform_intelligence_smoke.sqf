/*
    RAV 2.1.0 platform-intelligence smoke test.

    Setup on the server in a disposable mission:
      rav_test_platform_group = group tankCrewLeader;
      rav_test_platform_role = "ARMOR"; // ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, GENERAL
      [] execVM "tests\\platform_intelligence_smoke.sqf";

    The group must be AI-only, server-local, and have at least one living AI
    crew member in an existing vehicle. This test only reads platform state.
*/
if (!isServer) exitWith {false};
private _group = missionNamespace getVariable ["rav_test_platform_group", grpNull];
private _role = toUpper (missionNamespace getVariable ["rav_test_platform_role", "GENERAL"]);
private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

if (isNull _group) exitWith {
    _errors pushBack "Set rav_test_platform_group to a server-local AI crew group.";
    missionNamespace setVariable ["rav_test_platform_intelligence_result", _result];
    _result
};

private _assetId = format ["RAV_TEST_PLATFORM_%1", floor (diag_tickTime * 1000)];
private _registered = [_assetId, _group, _role, 100, 5000] call rav_fnc_registerCombatAsset;
_checks set ["assetRegistered", _registered];
if (!_registered) then {
    _errors pushBack "Asset registration failed. Verify the group is AI-only, local, not already registered, and occupies a vehicle.";
} else {
    private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _vehicles = _asset getOrDefault ["vehicles", []];
    private _vehicle = if (count _vehicles > 0) then {_vehicles select 0} else {objNull};
    private _platform = [_vehicle] call rav_fnc_analyzeCombatPlatform;
    private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;

    _checks set ["platformProfileReturnedMap", _platform isEqualType createHashMap];
    private _invalidPlatform = [objNull] call rav_fnc_analyzeCombatPlatform;
    _checks set ["invalidVehicleRejected", !(_invalidPlatform getOrDefault ["valid", true])];
    _checks set ["profileHasTurretProfiles", "turretProfiles" in (keys _platform)];
    _checks set ["profileHasAmmoTotals", "loadedRounds" in (keys _platform)];
    _checks set ["turretProfilesAreArray", (_platform getOrDefault ["turretProfiles", 0]) isEqualType []];
    _checks set ["readinessReturnedMap", _readiness isEqualType createHashMap];
    _checks set ["readinessHasDeployFlag", "canDeploy" in (keys _readiness)];
    _checks set ["readinessHasPlatformProfile", (_readiness getOrDefault ["platformProfile", 0]) isEqualType createHashMap];

    if !(_platform getOrDefault ["valid", false]) then {_errors pushBack format ["Platform analysis failed: %1", _platform getOrDefault ["reason", "UNKNOWN"]]};
    if !(_readiness getOrDefault ["canDeploy", false]) then {_errors pushBack format ["Registered support asset was not deployable: %1", _readiness getOrDefault ["reason", "UNKNOWN"]]};

    private _operator = _readiness getOrDefault ["weaponOperator", objNull];
    private _selectedVehicle = _readiness getOrDefault ["vehicle", objNull];
    if (_readiness getOrDefault ["canEngage", false]) then {
        _checks set ["engageHasOperator", !isNull _operator];
        _checks set ["engageOperatorInSelectedVehicle", !isNull _operator && {!isNull _selectedVehicle} && {vehicle _operator isEqualTo _selectedVehicle}];
        _checks set ["engageHasLoadedAmmo", (_readiness getOrDefault ["operatorLoadedRounds", 0]) > 0];
        _checks set ["engageHasTurretPath", count (_readiness getOrDefault ["operatorTurretPath", []]) > 0 || {(_readiness getOrDefault ["operatorTurretPath", []]) isEqualTo [-1]}];
        if !(_checks get "engageHasOperator") then {_errors pushBack "Readiness allowed engagement without a weapon operator."};
        if !(_checks get "engageOperatorInSelectedVehicle") then {_errors pushBack "Selected weapon operator is not inside the selected vehicle."};
        if !(_checks get "engageHasLoadedAmmo") then {_errors pushBack "Readiness allowed engagement with no ammunition loaded on the selected operator turret."};
        if !(_checks get "engageHasTurretPath") then {_errors pushBack "Readiness selected an operator without a turret path."};
    };

    private _turretProfiles = _platform getOrDefault ["turretProfiles", []];
    private _badAmmoCounts = _turretProfiles findIf {
        (_x getOrDefault ["loadedRounds", -1]) < 0 || {(_x getOrDefault ["loadedMagazineCount", -1]) < 0}
    };
    _checks set ["turretAmmoCountsNonNegative", _badAmmoCounts < 0];
    if (_badAmmoCounts >= 0) then {_errors pushBack "A turret profile contains a negative ammo count."};

    [_assetId] call rav_fnc_unregisterCombatAsset;
};

_result set ["passed", count _errors isEqualTo 0];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_platform_intelligence_result", _result];
diag_log format ["[RAV TEST] platform intelligence result: %1", _result];
_result
