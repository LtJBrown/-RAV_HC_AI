/*
    RAV 3.1.0 NR6 compatibility foundation smoke test.
    Copy this file into a disposable mission under tests/ and run on the server:
      [] execVM "tests\\nr6_compatibility_smoke.sqf";
*/
if (!isServer) exitWith {false};

private _moduleClasses = [
    "NR6_HAL_Core_Module", "NR6_HAL_GenSettings_Module", "NR6_HAL_Leader_Module",
    "NR6_HAL_Leader_Settings_Module", "NR6_HAL_Leader_BehSettings_Module",
    "NR6_HAL_Leader_PersSettings_Module", "NR6_HAL_Leader_SupSettings_Module",
    "NR6_HAL_Leader_ObjSettings_Module", "NR6_HAL_Leader_IdleDecoy_Module",
    "NR6_HAL_Leader_WithdrawDecoy_Module", "NR6_HAL_Leader_SuppDecoy_Module",
    "NR6_HAL_Leader_Front_Module", "NR6_HAL_Leader_Objective_Module",
    "NR6_HAL_Leader_SimpleObjective_Module", "NR6_HAL_Leader_NavalObjective_Module",
    "NR6_HAL_Leader_AmmoDepot_Module", "NR6_HAL_Leader_Include_Module",
    "NR6_HAL_Leader_Exclude_Module", "NR6_HAL_Squad_AmmoDrop_Module",
    "NR6_HAL_Squad_AOnly_Module", "NR6_HAL_Squad_CargoOnly_Module",
    "NR6_HAL_Squad_ROnly_Module", "NR6_HAL_Squad_ExReammo_Module",
    "NR6_HAL_Squad_ExMedic_Module", "NR6_HAL_Squad_ExRefuel_Module",
    "NR6_HAL_Squad_FirstToFight_Module", "NR6_HAL_Squad_RTBRRR_Module",
    "NR6_HAL_Squad_ExRepair_Module", "NR6_HAL_Squad_Garrison_Module",
    "NR6_HAL_Squad_NoAttack_Module", "NR6_HAL_Squad_NoCargo_Module",
    "NR6_HAL_Squad_NoDef_Module", "NR6_HAL_Squad_NoReports_Module",
    "NR6_HAL_Squad_Unable_Module", "NR6_HAL_Squad_NoRecon_Module",
    "NR6_HAL_Squad_NoFlank_Module", "NR6_HAL_Squad_SFBodyGuard_Module",
    "NR6_HAL_Squad_AlwaysKnownU_Module", "NR6_HAL_Squad_AlwaysUnKnownU_Module",
    "NR6_HAL_Squad_RCAS_Module", "NR6_HAL_Squad_RCAP_Module",
    "NR6_HAL_BBLeader_Module", "NR6_HAL_BBSettings_Module",
    "NR6_HAL_BBZone_Module", "NR6_HAL_BBLeader_Objective_Module"
];

private _missingClasses = _moduleClasses select {!isClass (configFile >> "CfgVehicles" >> _x)};
private _wrongDispatcher = _moduleClasses select {
    isClass (configFile >> "CfgVehicles" >> _x) &&
    {getText (configFile >> "CfgVehicles" >> _x >> "function") isNotEqualTo "rav_fnc_compatInitModule"}
};
private _hasAlias = isClass (configFile >> "CfgPatches" >> "NR6_HAL");
private _hasCompatPatch = isClass (configFile >> "CfgPatches" >> "rav_compat");
private _functionClasses = configFile >> "CfgFunctions" >> "rav" >> "compat";
private _missingFunctions = ["compatInitModule", "compatPostInit", "applyCompatModule"] select {!isClass (_functionClasses >> _x)};
private _moduleReport = missionNamespace getVariable ["rav_compat_module_report", createHashMap];
private _reportReady = missionNamespace getVariable ["rav_compat_initialized", false];

private _passed = count _missingClasses isEqualTo 0 &&
    {count _wrongDispatcher isEqualTo 0} &&
    {_hasAlias} && {_hasCompatPatch} && {count _missingFunctions isEqualTo 0};

private _result = createHashMapFromArray [
    ["passed", _passed],
    ["moduleClassCountExpected", count _moduleClasses],
    ["moduleClassCountFound", count _moduleClasses - count _missingClasses],
    ["missingClasses", _missingClasses],
    ["wrongDispatcher", _wrongDispatcher],
    ["hasNR6PatchAlias", _hasAlias],
    ["hasRAVCompatPatch", _hasCompatPatch],
    ["missingFunctions", _missingFunctions],
    ["moduleInitializationComplete", _reportReady],
    ["processedModuleCount", count _moduleReport],
    ["timestamp", diag_tickTime]
];
missionNamespace setVariable ["rav_nr6_compat_smoke_result", _result];
diag_log format ["[RAV NR6 COMPAT SMOKE] %1", _result];
if (!_passed) then {
    diag_log format ["[RAV NR6 COMPAT SMOKE] FAILED: missing=%1 dispatcher=%2 functions=%3 alias=%4 compat=%5", _missingClasses, _wrongDispatcher, _missingFunctions, _hasAlias, _hasCompatPatch];
} else {
    diag_log "[RAV NR6 COMPAT SMOKE] PASS: all compatibility class identities and dispatcher/function registrations exist.";
};

_passed
