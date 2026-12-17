/*
    RAV 2.2.0 combat target prioritization and ammunition-reserve smoke test.

    Setup on the dedicated server in a disposable mission:
      rav_test_platform_group = group tankCrewLeader;
      rav_test_platform_role = "ANTI_ARMOR";
      rav_test_platform_target = enemyTank; // optional, for target-score tests
      [] execVM "tests\\combat_target_prioritization_smoke.sqf";

    This test does not issue fire orders. It tests the selection/scoring helpers
    and calls the execution function with live fire disabled to validate its
    bounded, no-fire path.
*/
if (!isServer) exitWith {false};
private _group = missionNamespace getVariable ["rav_test_platform_group", grpNull];
private _role = toUpper (missionNamespace getVariable ["rav_test_platform_role", "ANTI_ARMOR"]);
private _target = missionNamespace getVariable ["rav_test_platform_target", objNull];
private _oldLiveFire = missionNamespace getVariable ["rav_combat_support_live_fire", true];
private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

if (isNull _group || {!local _group} || {{isPlayer _x} count units _group > 0}) exitWith {
    _errors pushBack "Set rav_test_platform_group to a server-local AI-only vehicle crew group.";
    missionNamespace setVariable ["rav_test_combat_target_prioritization_result", _result];
    _result
};

private _assetId = format ["RAV_TEST_TARGET_PROFILE_%1", floor (diag_tickTime * 1000)];
private _registered = [_assetId, _group, _role, 100, 5000, 2] call rav_fnc_registerCombatAsset;
_checks set ["assetRegisteredWithAmmoReserve", _registered];
if (!_registered) then {
    _errors pushBack "Combat asset registration failed; check crew, role, locality, and existing registrations.";
} else {
    private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
    private _asset = _assets get _assetId;
    private _reserve = _asset getOrDefault ["ammoReserveRounds", -1];
    _checks set ["perAssetAmmoReserveStored", _reserve isEqualTo 2];

    private _vehicle = ((_asset getOrDefault ["vehicles", []]) param [0, objNull]);
    private _platform = [_vehicle] call rav_fnc_analyzeCombatPlatform;
    private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
    _checks set ["readinessReturnedMap", _readiness isEqualType createHashMap];
    _checks set ["readinessExposesAmmoCompatibility", "ammoCompatibility" in (keys _readiness)];
    _checks set ["readinessExposesReserveEligibleRounds", "reserveEligibleRounds" in (keys _readiness)];

    private _roleSelection = [_platform, _role, ""] call rav_fnc_selectCombatTurret;
    _checks set ["turretSelectionReturnedMap", _roleSelection isEqualType createHashMap];
    _checks set ["selectedTurretHasOperatorAndPath", !isNull (_roleSelection getOrDefault ["operator", objNull]) && {"turretPath" in (keys _roleSelection)}];
    if ((_roleSelection getOrDefault ["canEngage", false]) && {isNull (_roleSelection getOrDefault ["operator", objNull])}) then {
        _errors pushBack "Turret selector returned canEngage without a weapon operator.";
    };

    // Synthetic per-turret case: known-compatible ammunition must beat a much
    // larger unclassified store, and known-incompatible ammunition must reject.
    private _operator = leader _group;
    private _knownAmmo = createHashMapFromArray [
        ["rounds", 12], ["usageFlagsKnown", true], ["antiArmor", true],
        ["antiVehicle", true], ["antiInfantry", false], ["antiAir", false]
    ];
    private _unknownAmmo = createHashMapFromArray [["rounds", 250], ["usageFlagsKnown", false]];
    private _wrongAmmo = createHashMapFromArray [
        ["rounds", 500], ["usageFlagsKnown", true], ["antiArmor", false],
        ["antiVehicle", false], ["antiInfantry", true], ["antiAir", false]
    ];
    private _syntheticProfile = createHashMapFromArray [
        ["valid", true],
        ["turretProfiles", [
            createHashMapFromArray [["turretPath", [0]], ["turretLocal", true], ["operator", _operator], ["operatorRole", "gunner"], ["weapons", ["test_cannon"]], ["loadedRounds", 250], ["ammoProfiles", [_unknownAmmo]]],
            createHashMapFromArray [["turretPath", [1]], ["turretLocal", true], ["operator", _operator], ["operatorRole", "gunner"], ["weapons", ["test_at"]], ["loadedRounds", 12], ["ammoProfiles", [_knownAmmo]]],
            createHashMapFromArray [["turretPath", [2]], ["turretLocal", true], ["operator", _operator], ["operatorRole", "gunner"], ["weapons", ["test_mg"]], ["loadedRounds", 500], ["ammoProfiles", [_wrongAmmo]]]
        ]]
    ];
    private _knownSelection = [_syntheticProfile, "ANTI_ARMOR", "ARMORED"] call rav_fnc_selectCombatTurret;
    _checks set ["knownCompatibleAmmoPreferred", (_knownSelection getOrDefault ["canEngage", false]) && {(_knownSelection getOrDefault ["turretPath", []]) isEqualTo [1]}];
    private _wrongSelection = [_syntheticProfile, "ANTI_AIR", "AIR"] call rav_fnc_selectCombatTurret;
    _checks set ["knownIncompatibleAmmoRejected", !(_wrongSelection getOrDefault ["canEngage", false])];
    private _unknownSelection = [createHashMapFromArray [
        ["valid", true],
        ["turretProfiles", [createHashMapFromArray [
            ["turretPath", [3]], ["turretLocal", true], ["operator", _operator],
            ["operatorRole", "gunner"], ["weapons", ["mod_weapon"]],
            ["loadedRounds", 20], ["ammoProfiles", [_unknownAmmo]]
        ]]]
    ], "ANTI_ARMOR", "ARMORED"] call rav_fnc_selectCombatTurret;
    _checks set ["unknownModAmmoUsesExplicitFallback", (_unknownSelection getOrDefault ["canEngage", false]) && {(_unknownSelection getOrDefault ["ammoCompatibility", ""]) isEqualTo "UNKNOWN_FALLBACK"}];

    if (!(_checks get "knownCompatibleAmmoPreferred")) then {_errors pushBack "Turret selector did not prefer known compatible ammo over a larger unknown store."};
    if (!(_checks get "knownIncompatibleAmmoRejected")) then {_errors pushBack "Turret selector accepted known-incompatible ammunition."};
    if (!(_checks get "unknownModAmmoUsesExplicitFallback")) then {_errors pushBack "Unknown mod ammo fallback was not reported explicitly."};

    if (!isNull _target && {alive _target}) then {
        private _assessment = createHashMapFromArray [
            ["valid", true], ["category", "ARMORED"], ["knowledge", 3],
            ["visibility", 0.8], ["distance", 500]
        ];
        private _contact = createHashMapFromArray [["confidence", 0.8], ["strength", 4]];
        private _request = createHashMapFromArray [["objectiveId", ""], ["effectiveEngagementRange", 2500]];
        private _antiArmorScore = [_target, _assessment, _contact, _request, "ANTI_ARMOR"] call rav_fnc_scoreCombatSupportTarget;
        private _antiAirScore = [_target, _assessment, _contact, _request, "ANTI_AIR"] call rav_fnc_scoreCombatSupportTarget;
        _checks set ["roleTargetScoreValid", _antiArmorScore getOrDefault ["valid", false]];
        _checks set ["roleMismatchRejected", !(_antiAirScore getOrDefault ["valid", true])];
        if !(_checks get "roleMismatchRejected") then {_errors pushBack "Target scorer did not reject an armor target for an anti-air role."};
    } else {
        _checks set ["roleTargetScoreValid", "SKIPPED_NO_TARGET_ENTITY"];
        _checks set ["roleMismatchRejected", "SKIPPED_NO_TARGET_ENTITY"];
    };

    // Verify the combat execution phase runs but cannot issue live fire in test mode.
    missionNamespace setVariable ["rav_combat_support_live_fire", false];
    private _execution = [] call rav_fnc_executeCombatSupport;
    _checks set ["executionReturnsMap", _execution isEqualType createHashMap];
    _checks set ["executionHasAmmoConservationCounters", "ammoReserveHolds" in (keys _execution) && {"emergencyReserveOverrides" in (keys _execution)}];
    if !(_checks get "executionHasAmmoConservationCounters") then {_errors pushBack "Combat execution result is missing ammo-conservation counters."};
    [_assetId] call rav_fnc_unregisterCombatAsset;
};

missionNamespace setVariable ["rav_combat_support_live_fire", _oldLiveFire];
_result set ["passed", count _errors isEqualTo 0];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_combat_target_prioritization_result", _result];
diag_log format ["[RAV TEST] combat target prioritization result: %1", _result];
_result
