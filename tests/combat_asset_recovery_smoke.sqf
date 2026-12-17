/*
    RAV_HC_AI 2.5.0 asset recovery and crew replacement smoke test.

    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\combat_asset_recovery_smoke.sqf";

    This smoke test does not create vehicles/groups, register live recovery
    platforms, move crew, attach ropes, or issue driving orders. It validates
    safe invalid-input handling and the recovery manager's empty-state contract.
*/
if (!isServer) exitWith {false};

private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []],
    ["startedAt", diag_tickTime], ["version", "2.5.0"]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

private _invalidRecoveryRegistration = ["", objNull, 50, 8] call rav_fnc_registerVehicleRecoveryAsset;
_checks set ["invalidRecoveryPlatformRejected", !_invalidRecoveryRegistration];
if (_invalidRecoveryRegistration) then {_errors pushBack "An invalid recovery platform registration was accepted."};

private _invalidRecoveryRemoval = [""] call rav_fnc_unregisterVehicleRecoveryAsset;
_checks set ["invalidRecoveryRemovalRejected", !_invalidRecoveryRemoval];
if (_invalidRecoveryRemoval) then {_errors pushBack "An empty recovery platform ID was accepted for removal."};

private _invalidCrewRestore = [createHashMap, objNull] call rav_fnc_replenishCombatAssetCrew;
_checks set ["invalidCrewRestoreIsSafe", _invalidCrewRestore isEqualType createHashMap && {!(_invalidCrewRestore getOrDefault ["ready", true])}];
if !(_checks get "invalidCrewRestoreIsSafe") then {_errors pushBack "Crew restoration did not safely reject an invalid asset."};

private _oldAssets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _oldRequests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _oldPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _oldRecoveryAssets = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
private _oldEnabled = missionNamespace getVariable ["rav_combat_asset_recovery_enabled", true];
private _oldRecoveryStats = missionNamespace getVariable ["rav_combat_asset_recovery_stats", createHashMap];

missionNamespace setVariable ["rav_combat_assets", createHashMap];
missionNamespace setVariable ["rav_combat_support_requests", createHashMap];
missionNamespace setVariable ["rav_supply_points", createHashMap];
missionNamespace setVariable ["rav_vehicle_recovery_assets", createHashMap];
missionNamespace setVariable ["rav_combat_asset_recovery_enabled", false];
private _emptyState = call rav_fnc_processCombatAssetRecovery;

missionNamespace setVariable ["rav_combat_assets", _oldAssets];
missionNamespace setVariable ["rav_combat_support_requests", _oldRequests];
missionNamespace setVariable ["rav_supply_points", _oldPoints];
missionNamespace setVariable ["rav_vehicle_recovery_assets", _oldRecoveryAssets];
missionNamespace setVariable ["rav_combat_asset_recovery_enabled", _oldEnabled];
missionNamespace setVariable ["rav_combat_asset_recovery_stats", _oldRecoveryStats];

private _requiredStats = [
    "assetsChecked", "recoveryRequests", "recoveryAssetsDispatched", "vehiclesTowed",
    "recoveryCompleted", "recoveryFailed", "waitingRecoveryAsset", "waitingRepairPoint",
    "waitingCrewEvacuation", "externalRecoveryRequired", "recoveryTimeouts"
];
private _statsPresent = _emptyState isEqualType createHashMap && {
    (_requiredStats findIf {!(_x in (keys _emptyState))}) < 0
};
_checks set ["emptyRecoveryManagerReturnsAllStats", _statsPresent];
if (!_statsPresent) then {_errors pushBack "The recovery manager did not return the full empty-state statistics contract."};

_result set ["finishedAt", diag_tickTime];
_result set ["passed", count _errors isEqualTo 0];
missionNamespace setVariable ["rav_test_combat_asset_recovery_result", _result];
diag_log format ["[RAV TEST] combat asset recovery result: %1", _result];
_result
