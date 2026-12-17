/*
    RAV_HC_AI 2.6.0 tracked and modded vehicle recovery smoke test.

    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\tracked_vehicle_recovery_smoke.sqf";

    This test creates no vehicles or groups, issues no movement/fire orders,
    and does not create ropes. It validates profile resolution, native-tow
    guardrails, and the empty recovery-manager statistics contract.
*/
if (!isServer) exitWith {false};

private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []],
    ["startedAt", diag_tickTime], ["version", "2.6.0"]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

private _oldProfiles = missionNamespace getVariable ["rav_vehicle_recovery_profiles", createHashMap];
private _oldGlobalHandler = missionNamespace getVariable ["rav_vehicle_recovery_custom_handler", {}];
private _hadGlobalHandler = !(isNil {missionNamespace getVariable "rav_vehicle_recovery_custom_handler"});
private _profiles = createHashMapFromArray [
    ["RAV_TEST_TRACKED_CLASS", createHashMapFromArray [
        ["targetMode", "TRACKED_WINCH"], ["platformEligible", true], ["ropeLength", 12]
    ]],
    ["RAV_TEST_CUSTOM_CLASS", createHashMapFromArray [
        ["targetMode", "CUSTOM_HANDLER"], ["platformEligible", false], ["handler", {false}]
    ]],
    ["RAV_TEST_BAD_NATIVE_CLASS", createHashMapFromArray [
        ["targetMode", "CAR_TOW"], ["platformEligible", false]
    ]],
    ["RAV_TEST_EXTERNAL_CLASS", createHashMapFromArray [
        ["targetMode", "EXTERNAL"], ["handler", {true}]
    ]]
];
missionNamespace setVariable ["rav_vehicle_recovery_profiles", _profiles];
missionNamespace setVariable ["rav_vehicle_recovery_custom_handler", nil];

private _tracked = ["RAV_TEST_TRACKED_CLASS", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["trackedProfileUsesRopeWinch", (_tracked getOrDefault ["targetMode", ""]) isEqualTo "TRACKED_WINCH"];
_checks set ["customPlatformCanOptIn", _tracked getOrDefault ["platformEligible", false]];
_checks set ["profileRopeLengthResolved", (_tracked getOrDefault ["ropeLength", -1]) isEqualTo 12];
if !(_checks get "trackedProfileUsesRopeWinch") then {_errors pushBack "Tracked profile did not resolve to TRACKED_WINCH."};
if !(_checks get "customPlatformCanOptIn") then {_errors pushBack "Explicit platform eligibility was not honored."};
if !(_checks get "profileRopeLengthResolved") then {_errors pushBack "Per-class rope length was not resolved."};

private _custom = ["RAV_TEST_CUSTOM_CLASS", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["classSpecificHandlerResolved", (_custom getOrDefault ["targetMode", ""]) isEqualTo "CUSTOM_HANDLER" && {_custom getOrDefault ["hasHandler", false]}];
if !(_checks get "classSpecificHandlerResolved") then {_errors pushBack "Class-specific custom recovery callback was not resolved."};

private _badNative = ["RAV_TEST_BAD_NATIVE_CLASS", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["nativeTowRejectedForUnknownSimulation", (_badNative getOrDefault ["targetMode", ""]) isEqualTo "EXTERNAL" && {(_badNative getOrDefault ["reason", ""]) isEqualTo "NATIVE_TOW_REQUIRES_CARX_TARGET"}];
if !(_checks get "nativeTowRejectedForUnknownSimulation") then {_errors pushBack "Native setTowParent mode was allowed for a non-CarX class."};

private _external = ["RAV_TEST_EXTERNAL_CLASS", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["explicitExternalModeOverridesHandler", (_external getOrDefault ["targetMode", ""]) isEqualTo "EXTERNAL" && {_external getOrDefault ["hasHandler", false]}];
if !(_checks get "explicitExternalModeOverridesHandler") then {_errors pushBack "Explicit EXTERNAL mode did not remain an external-recovery state."};

private _unknown = ["RAV_TEST_UNPROFILED_CLASS", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["unknownSimulationRequiresExternalRecovery", (_unknown getOrDefault ["targetMode", ""]) isEqualTo "EXTERNAL"];
if !(_checks get "unknownSimulationRequiresExternalRecovery") then {_errors pushBack "Unprofiled custom simulation was not held for external recovery."};

private _emptyClass = ["", "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
_checks set ["emptyClassRejected", !(_emptyClass getOrDefault ["valid", true])];
if !(_checks get "emptyClassRejected") then {_errors pushBack "Empty vehicle class was accepted."};

private _vanillaTankClass = "B_MBT_01_cannon_F";
if (isClass (configFile >> "CfgVehicles" >> _vanillaTankClass)) then {
    missionNamespace setVariable ["rav_vehicle_recovery_profiles", createHashMap];
    private _vanillaTank = [_vanillaTankClass, "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
    _checks set ["vanillaTankXDefaultsToTrackedWinch", (_vanillaTank getOrDefault ["simulation", ""]) isEqualTo "tankx" && {(_vanillaTank getOrDefault ["targetMode", ""]) isEqualTo "TRACKED_WINCH"}];
    if !(_checks get "vanillaTankXDefaultsToTrackedWinch") then {_errors pushBack "TankX config did not default to tracked winch recovery."};

    missionNamespace setVariable ["rav_vehicle_recovery_profiles", createHashMapFromArray [
        [_vanillaTankClass, createHashMapFromArray [["targetMode", "CAR_TOW"]]]
    ]];
    private _nativeTankOverride = [_vanillaTankClass, "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
    _checks set ["nativeTowOverrideRejectedForTankX", (_nativeTankOverride getOrDefault ["targetMode", ""]) isEqualTo "EXTERNAL" && {(_nativeTankOverride getOrDefault ["reason", ""]) isEqualTo "NATIVE_TOW_REQUIRES_CARX_TARGET"}];
    if !(_checks get "nativeTowOverrideRejectedForTankX") then {_errors pushBack "TankX was allowed to use the native CarX tow-parent path."};

    missionNamespace setVariable ["rav_vehicle_recovery_profiles", createHashMapFromArray [
        ["simulation:tankx", createHashMapFromArray [["targetMode", "TRACKED_WINCH"], ["platformEligible", true], ["ropeLength", 15]]]
    ]];
    private _simulationProfile = [_vanillaTankClass, "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
    _checks set ["simulationWideModProfileResolved", (_simulationProfile getOrDefault ["profileSource", ""]) isEqualTo "SIMULATION" && {(_simulationProfile getOrDefault ["ropeLength", 0]) isEqualTo 15}];
    if !(_checks get "simulationWideModProfileResolved") then {_errors pushBack "Simulation-wide modded recovery profile was not resolved."};
};
private _vanillaCarClass = "B_MRAP_01_F";
if (isClass (configFile >> "CfgVehicles" >> _vanillaCarClass)) then {
    missionNamespace setVariable ["rav_vehicle_recovery_profiles", createHashMap];
    private _vanillaCar = [_vanillaCarClass, "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
    _checks set ["carXDefaultsToNativeTow", (_vanillaCar getOrDefault ["simulation", ""]) isEqualTo "carx" && {(_vanillaCar getOrDefault ["targetMode", ""]) isEqualTo "CAR_TOW"}];
    if !(_checks get "carXDefaultsToNativeTow") then {_errors pushBack "CarX config did not default to native towing."};
};

private _oldAssets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _oldRequests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _oldPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _oldRecoveryAssets = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
private _oldEnabled = missionNamespace getVariable ["rav_combat_asset_recovery_enabled", true];
private _oldStats = missionNamespace getVariable ["rav_combat_asset_recovery_stats", createHashMap];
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
missionNamespace setVariable ["rav_combat_asset_recovery_stats", _oldStats];

private _requiredStats = [
    "assetsChecked", "recoveryRequests", "recoveryAssetsDispatched", "vehiclesTowed",
    "recoveryCompleted", "recoveryFailed", "waitingRecoveryAsset", "waitingRepairPoint",
    "waitingCrewEvacuation", "externalRecoveryRequired", "recoveryTimeouts",
    "trackedWinchDispatches", "trackedWinchOperations", "trackedWinchCompleted",
    "moddedVehicleTargets", "profiledVehicleTargets", "customRecoveryHandlersUsed"
];
_checks set ["recoveryManagerStatsComplete", _emptyState isEqualType createHashMap && {(_requiredStats findIf {!(_x in (keys _emptyState))}) < 0}];
if !(_checks get "recoveryManagerStatsComplete") then {_errors pushBack "Recovery manager did not return all 2.6.0 statistics."};

missionNamespace setVariable ["rav_vehicle_recovery_profiles", _oldProfiles];
if (_hadGlobalHandler) then {
    missionNamespace setVariable ["rav_vehicle_recovery_custom_handler", _oldGlobalHandler];
} else {
    missionNamespace setVariable ["rav_vehicle_recovery_custom_handler", nil];
};

_result set ["finishedAt", diag_tickTime];
_result set ["passed", count _errors isEqualTo 0];
missionNamespace setVariable ["rav_test_tracked_vehicle_recovery_result", _result];
diag_log format ["[RAV TEST] tracked/modded vehicle recovery result: %1", _result];
_result
