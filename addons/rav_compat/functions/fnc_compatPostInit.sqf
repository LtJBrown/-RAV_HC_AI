/*
    Applies NR6 mission modules in deterministic dependency order.
    This is an initial compatibility layer, not a claim of full NR6 parity.
*/
if (!isServer) exitWith {false};
if (missionNamespace getVariable ["rav_compat_postinit_started", false]) exitWith {true};
missionNamespace setVariable ["rav_compat_postinit_started", true];

[] spawn {
    sleep 1;

    private _knownClasses = [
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

    private _modules = + (missionNamespace getVariable ["rav_compat_pending_modules", []]);
    {
        if (typeOf _x in _knownClasses) then {
            // Core is explicitly trigger-activated. Only import it once the
            // Module_F dispatcher has received its activated=true callback.
            if ((typeOf _x) isNotEqualTo "NR6_HAL_Core_Module" || {_x in _modules}) then {
                _modules pushBackUnique _x;
            };
        };
    } forEach (allMissionObjects "Module_F");

    private _orderedClasses = [
        ["NR6_HAL_Core_Module", "NR6_HAL_GenSettings_Module"],
        ["NR6_HAL_Leader_Module"],
        ["NR6_HAL_Leader_Settings_Module", "NR6_HAL_Leader_BehSettings_Module", "NR6_HAL_Leader_PersSettings_Module", "NR6_HAL_Leader_SupSettings_Module", "NR6_HAL_Leader_ObjSettings_Module", "NR6_HAL_Leader_Include_Module", "NR6_HAL_Leader_Exclude_Module"],
        ["NR6_HAL_Leader_SimpleObjective_Module", "NR6_HAL_Leader_Objective_Module"],
        ["NR6_HAL_Leader_NavalObjective_Module", "NR6_HAL_Leader_AmmoDepot_Module", "NR6_HAL_Leader_IdleDecoy_Module", "NR6_HAL_Leader_WithdrawDecoy_Module", "NR6_HAL_Leader_SuppDecoy_Module", "NR6_HAL_Leader_Front_Module", "NR6_HAL_Squad_AmmoDrop_Module", "NR6_HAL_Squad_AOnly_Module", "NR6_HAL_Squad_CargoOnly_Module", "NR6_HAL_Squad_ROnly_Module", "NR6_HAL_Squad_ExReammo_Module", "NR6_HAL_Squad_ExMedic_Module", "NR6_HAL_Squad_ExRefuel_Module", "NR6_HAL_Squad_FirstToFight_Module", "NR6_HAL_Squad_RTBRRR_Module", "NR6_HAL_Squad_ExRepair_Module", "NR6_HAL_Squad_Garrison_Module", "NR6_HAL_Squad_NoAttack_Module", "NR6_HAL_Squad_NoCargo_Module", "NR6_HAL_Squad_NoDef_Module", "NR6_HAL_Squad_NoReports_Module", "NR6_HAL_Squad_Unable_Module", "NR6_HAL_Squad_NoRecon_Module", "NR6_HAL_Squad_NoFlank_Module", "NR6_HAL_Squad_SFBodyGuard_Module", "NR6_HAL_Squad_AlwaysKnownU_Module", "NR6_HAL_Squad_AlwaysUnKnownU_Module", "NR6_HAL_Squad_RCAS_Module", "NR6_HAL_Squad_RCAP_Module", "NR6_HAL_BBLeader_Module", "NR6_HAL_BBSettings_Module", "NR6_HAL_BBZone_Module", "NR6_HAL_BBLeader_Objective_Module"]
    ];

    {
        private _classPass = _x;
        {
            if (typeOf _x in _classPass) then {[_x] call rav_fnc_applyCompatModule};
        } forEach _modules;
    } forEach _orderedClasses;

    missionNamespace setVariable ["rav_compat_bootstrap_complete", true];
    missionNamespace setVariable ["rav_compat_initialized", true];
    private _reports = missionNamespace getVariable ["rav_compat_module_report", createHashMap];
    private _supported = 0;
    private _partial = 0;
    private _unsupported = 0;
    {
        private _entry = _reports get _x;
        switch (_entry getOrDefault ["status", "UNSUPPORTED"]) do {
            case "SUPPORTED": {_supported = _supported + 1};
            case "PARTIAL": {_partial = _partial + 1};
            default {_unsupported = _unsupported + 1};
        };
    } forEach (keys _reports);
    ["NR6 compatibility initialized: %1 mapped, %2 partial, %3 unsupported module instances.", [_supported, _partial, _unsupported]] call rav_fnc_log;
};
true
