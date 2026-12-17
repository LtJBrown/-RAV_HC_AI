/*
    RAV HC AI 3.0.0 release-integrity smoke test.

    Run on a disposable dedicated-server mission after loading all RAV PBOs:
      [] execVM "tests\\release_integrity_smoke.sqf";

    This test is read-only. It creates no groups, vehicles, waypoints, stock,
    deliveries, or fire orders.
*/
if (!isServer) exitWith {false};

private _version = missionNamespace getVariable ["rav_core_version", "UNKNOWN"];
private _requiredFunctions = [
    "rav_fnc_runCommander",
    "rav_fnc_registerObjective",
    "rav_fnc_processAssignments",
    "rav_fnc_scanContacts",
    "rav_fnc_executeCombatSupport",
    "rav_fnc_processCombatAssetRecovery",
    "rav_fnc_processTransport",
    "rav_fnc_processReinforcements",
    "rav_fnc_processSupplyRequests",
    "rav_fnc_manageSupplyNetwork",
    "rav_fnc_processSupplyDeliveries",
    "rav_fnc_getSupplyReadinessReport",
    "rav_fnc_isSupplyDeliveryPhaseTimedOut",
    "rav_fnc_reconcileSupplyDelivery"
];
private _checks = createHashMapFromArray [
    ["coreVersionIs3_0_0", _version isEqualTo "3.0.0"],
    ["requiredFunctionsPresent", true]
];
private _missing = [];
{
    if (isNil _x) then {_missing pushBack _x};
} forEach _requiredFunctions;
_checks set ["requiredFunctionsPresent", count _missing isEqualTo 0];

private _result = createHashMapFromArray [
    ["version", _version], ["passed", (_checks get "coreVersionIs3_0_0") && {_checks get "requiredFunctionsPresent"}],
    ["checks", _checks], ["missingFunctions", _missing], ["checkedAt", diag_tickTime]
];
missionNamespace setVariable ["rav_release_integrity_smoke_result", _result];
diag_log format ["[RAV TEST] release integrity 3.0.0: %1", _result];
_result
