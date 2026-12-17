/*
    Run from a disposable mission after placing the native RAV modules.
    Report checks to the RPT; this test does not alter registered mission state.
*/
if (!isServer) exitWith {false};

private _classes = [
    "RAV_Core_Module",
    "RAV_Commander_Settings_Module",
    "RAV_Commander_Module",
    "RAV_Objective_Module",
    "RAV_Group_Control_Module",
    "RAV_Combat_Asset_Module",
    "RAV_Reserve_Module",
    "RAV_Transport_Module",
    "RAV_Supply_Point_Module"
];
private _missing = _classes select {!isClass (configFile >> "CfgVehicles" >> _x)};
private _functionsPresent = !isNil "rav_fnc_editorInitModule" && {!isNil "rav_fnc_applyEditorModule"};
private _appliedModules = (allMissionObjects "Logic") select {
    _x isKindOf "RAV_Module_Base" && {_x getVariable ["rav_editor_applied", false]}
};
private _modulesWithoutRegistration = _appliedModules select {
    (_x getVariable ["rav_editor_result_count", 0]) isEqualTo 0
};
private _failed = count _missing > 0 || {!_functionsPresent};

 diag_log format [
    "[RAV][NATIVE_EDEN_SMOKE] classCount=%1 missing=%2 functionsPresent=%3 appliedModules=%4 bootstrap=%5",
    count _classes,
    _missing,
    _functionsPresent,
    count _appliedModules,
    missionNamespace getVariable ["rav_editor_bootstrap_complete", false]
];
if (count _modulesWithoutRegistration > 0) then {
    diag_log format [
        "[RAV][NATIVE_EDEN_SMOKE] NOTE: %1 applied module(s) did not register an object/group/asset. Check sync links, IDs, sides, and module settings.",
        count _modulesWithoutRegistration
    ];
};

if (_failed) then {
    diag_log "[RAV][NATIVE_EDEN_SMOKE] FAIL: missing module config or registered functions.";
} else {
    diag_log "[RAV][NATIVE_EDEN_SMOKE] PASS: all native module classes and dispatcher functions are present.";
};

!_failed
