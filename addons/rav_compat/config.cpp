#include "script_component.hpp"

class CfgPatches {
    class rav_compat {
        name = "RAV HC AI - NR6 Mission Compatibility";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_core", "rav_commander"};
        author = "RAV HC AI Development";
        version = "3.1.0";
    };

    // Mission.sqm files commonly list NR6_HAL as a required addon. This alias
    // allows those references to resolve when the original NR6-HAL PBO is removed.
    // Do not load the original NR6_HAL addon alongside RAV: module class names clash.
    class NR6_HAL {
        name = "NR6-HAL compatibility provided by RAV";
        units[] = {
            "NR6_HAL_Core_Module", "NR6_HAL_GenSettings_Module",
            "NR6_HAL_Leader_Module", "NR6_HAL_Leader_Settings_Module",
            "NR6_HAL_Leader_BehSettings_Module", "NR6_HAL_Leader_PersSettings_Module",
            "NR6_HAL_Leader_SupSettings_Module", "NR6_HAL_Leader_ObjSettings_Module",
            "NR6_HAL_Leader_IdleDecoy_Module", "NR6_HAL_Leader_WithdrawDecoy_Module",
            "NR6_HAL_Leader_SuppDecoy_Module", "NR6_HAL_Leader_Front_Module",
            "NR6_HAL_Leader_Objective_Module", "NR6_HAL_Leader_SimpleObjective_Module",
            "NR6_HAL_Leader_NavalObjective_Module", "NR6_HAL_Leader_AmmoDepot_Module",
            "NR6_HAL_Leader_Include_Module", "NR6_HAL_Leader_Exclude_Module",
            "NR6_HAL_Squad_AmmoDrop_Module", "NR6_HAL_Squad_AOnly_Module",
            "NR6_HAL_Squad_CargoOnly_Module", "NR6_HAL_Squad_ROnly_Module",
            "NR6_HAL_Squad_ExReammo_Module", "NR6_HAL_Squad_ExMedic_Module",
            "NR6_HAL_Squad_ExRefuel_Module", "NR6_HAL_Squad_FirstToFight_Module",
            "NR6_HAL_Squad_RTBRRR_Module", "NR6_HAL_Squad_ExRepair_Module",
            "NR6_HAL_Squad_Garrison_Module", "NR6_HAL_Squad_NoAttack_Module",
            "NR6_HAL_Squad_NoCargo_Module", "NR6_HAL_Squad_NoDef_Module",
            "NR6_HAL_Squad_NoReports_Module", "NR6_HAL_Squad_Unable_Module",
            "NR6_HAL_Squad_NoRecon_Module", "NR6_HAL_Squad_NoFlank_Module",
            "NR6_HAL_Squad_SFBodyGuard_Module", "NR6_HAL_Squad_AlwaysKnownU_Module",
            "NR6_HAL_Squad_AlwaysUnKnownU_Module", "NR6_HAL_Squad_RCAS_Module",
            "NR6_HAL_Squad_RCAP_Module", "NR6_HAL_BBLeader_Module",
            "NR6_HAL_BBSettings_Module", "NR6_HAL_BBZone_Module",
            "NR6_HAL_BBLeader_Objective_Module"
        };
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_compat"};
        version = "3.1.0";
    };
};

class CfgFunctions {
    class rav {
        class compat {
            file = "\z\rav\addons\compat\functions";
            class compatInitModule {};
            class compatPostInit { postInit = 1; };
            class applyCompatModule {};
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class NR6_HAL_LEADER_MODULES: NO_CATEGORY { displayName = "HAL Commanders (RAV)"; };
    class NR6_HAL_Objectives_MODULES: NO_CATEGORY { displayName = "HAL Objectives (RAV)"; };
    class NR6_HAL_Util_MODULES: NO_CATEGORY { displayName = "HAL Utilities (RAV)"; };
    class NR6_HAL_Attributes_MODULES: NO_CATEGORY { displayName = "HAL Attributes (RAV)"; };
    class NR6_HAL_BASE_MODULES: NO_CATEGORY { displayName = "HAL Core (RAV)"; };
    class NR6_HAL_BB_MODULES: NO_CATEGORY { displayName = "HAL High Command (RAV compatibility)"; };
    class NR6_HAL_SProp_MODULES: NO_CATEGORY { displayName = "HAL Squad Properties (RAV)"; };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ArgumentsBaseUnits;
        class ModuleDescription;
        class AttributeValues;
    };

    class RAV_NR6_ModuleBase: Module_F {
        scope = 1;
        displayName = "RAV NR6 compatibility module";
        function = "rav_fnc_compatInitModule";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        // Keep logic objects alive until the ordered compatibility pass has read their attributes.
        isDisposable = 0;
        is3DEN = 0;
        category = "NR6_HAL_BASE_MODULES";
        class Arguments: ArgumentsBaseUnits {};
        class ModuleDescription: ModuleDescription {
            description = "NR6-HAL mission module identity handled by RAV compatibility.";
            sync[] = {"LocationArea_F"};
            class LocationArea_F {
                description = "Synchronize to the commander or units as appropriate.";
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
                synced[] = {"Anything"};
            };
        };
    };

    class NR6_HAL_Core_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "HAL Core (RAV)"; category = "NR6_HAL_BASE_MODULES";
        isTriggerActivated = 1;
        class Arguments: ArgumentsBaseUnits {
            class RydHQ_Wait { displayName = "Startup Delay"; description = "Delay before RAV begins commander cycles."; typeName = "NUMBER"; defaultValue = "15"; };
        };
    };
    class NR6_HAL_GenSettings_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "HAL General Settings (RAV)"; category = "NR6_HAL_BASE_MODULES";
        class Arguments: ArgumentsBaseUnits {
            class RydxHQ_ReconCargo { displayName = "Enable Cargo Recon (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_SynchroAttack { displayName = "Synchronized Attacks (RAV coordinated attack phases)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydxHQ_HQChat { displayName = "Commander Chat Orders (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_AIChatDensity { displayName = "Radio Comms Presence (not currently mapped)"; typeName = "NUMBER"; defaultValue = "100"; };
            class RydxHQ_InfoMarkersID { displayName = "Group ID BFT Markers (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_Actions { displayName = "Squad Leader Actions (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_ActionsMenu { displayName = "Actions Menu (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_NoRestPlayers { displayName = "Disable Withdraw For Player Squad Leaders"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_NoCargoPlayers { displayName = "Disable Cargo For Player Squad Leaders"; typeName = "BOOL"; defaultValue = "True"; };
            class RydHQx_PlayerCargoCheckLoopTime { displayName = "Player Transport Check Time (not currently mapped)"; typeName = "NUMBER"; defaultValue = "2"; };
            class RydxHQ_DisembarkRange { displayName = "Disembark On Enemy Contact (not currently mapped)"; typeName = "NUMBER"; defaultValue = "200"; };
            class RydxHQ_CargoObjRange { displayName = "Distance To Use Transport (not currently mapped)"; typeName = "NUMBER"; defaultValue = "1500"; };
            class RydxHQ_LZ { displayName = "Enable LZ System (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_GarrisonV2 { displayName = "NR6 Sites Garrisons (not currently mapped)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_NEAware { displayName = "Squad Info Share Range (not currently mapped)"; typeName = "NUMBER"; defaultValue = "500"; };
            class RydxHQ_SlingDrop { displayName = "Sling Load Ammo Drop (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydxHQ_RHQAutoFill { displayName = "Automatic Force Classification (RAV always snapshots eligible groups)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydxHQ_PathFinding { displayName = "Pathfinding Increments (RAV uses bounded route heuristics)"; typeName = "NUMBER"; defaultValue = "0"; };
            class RydxHQ_MagicHeal { displayName = "ACE Magic Heal (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydxHQ_MagicRepair { displayName = "Magic Repair (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydxHQ_MagicRearm { displayName = "Magic Rearm (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydxHQ_MagicRefuel { displayName = "Magic Refuel (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydART_Safe { displayName = "Artillery Danger Close Range (not currently mapped)"; typeName = "NUMBER"; defaultValue = "250"; };
        };
    };
    class NR6_HAL_Leader_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "HAL Commander (RAV)"; category = "NR6_HAL_LEADER_MODULES";
        isDisposable = 0;
        class Arguments: ArgumentsBaseUnits {
            class LeaderType {
                displayName = "AI Commander Selection"; typeName = "STRING";
                class values {
                    class A { name = "Leader A"; value = "LeaderHQ"; default = 1; };
                    class B { name = "Leader B"; value = "LeaderHQB"; };
                    class C { name = "Leader C"; value = "LeaderHQC"; };
                    class D { name = "Leader D"; value = "LeaderHQD"; };
                    class E { name = "Leader E"; value = "LeaderHQE"; };
                    class F { name = "Leader F"; value = "LeaderHQF"; };
                    class G { name = "Leader G"; value = "LeaderHQG"; };
                    class H { name = "Leader H"; value = "LeaderHQH"; };
                };
            };
            class LeaderSide {
                displayName = "AI Leader Side"; typeName = "STRING";
                class values {
                    class west { name = "BLUFOR"; value = "west"; default = 1; };
                    class east { name = "OPFOR"; value = "east"; };
                    class resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class HQname { displayName = "AI HQ Callsign"; typeName = "STRING"; defaultValue = "RAV HQ"; };
        };
    };
    class NR6_HAL_Leader_Settings_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "Commander Settings (RAV)"; category = "NR6_HAL_LEADER_MODULES";
        class Arguments: ArgumentsBaseUnits {
            class RydHQ_ResetTime { displayName = "Cycle Duration (seconds)"; typeName = "NUMBER"; defaultValue = "150"; };
            class RydHQ_ResetOnDemand { displayName = "Cycles On Demand"; typeName = "BOOL"; defaultValue = "False"; };
            class RydHQ_SubAll { displayName = "Control All Side Groups"; typeName = "BOOL"; defaultValue = "False"; };
            class RydHQ_SubSynchro { displayName = "Control Synchronized Groups"; typeName = "BOOL"; defaultValue = "False"; };
            class RydHQ_ExInfo { displayName = "External Enemy Reports (RAV uses AI knowledge)"; typeName = "BOOL"; defaultValue = "True"; };
            class RydHQ_Debug { displayName = "Debug"; typeName = "BOOL"; defaultValue = "False"; };
            class RydHQ_InfoMarkers { displayName = "BFT Markers (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
            class RydHQ_SecTasks { displayName = "Objective Status Tasks (not currently mapped)"; typeName = "BOOL"; defaultValue = "False"; };
        };
    };
    class NR6_HAL_Leader_BehSettings_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Commander Behaviour Settings (compatibility placeholder)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_PersSettings_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Commander Personality Settings (compatibility placeholder)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_SupSettings_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Commander Support Settings (compatibility placeholder)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_ObjSettings_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Commander Objectives Settings (partial compatibility)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_IdleDecoy_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Idle Rally Point (not yet mapped)"; category = "NR6_HAL_Util_MODULES"; };
    class NR6_HAL_Leader_WithdrawDecoy_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Withdrawal Rally Point (not yet mapped)"; category = "NR6_HAL_Util_MODULES"; };
    class NR6_HAL_Leader_SuppDecoy_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Supports Rally Point (not yet mapped)"; category = "NR6_HAL_Util_MODULES"; };
    class NR6_HAL_Leader_Front_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Commander Front (not yet mapped)"; category = "NR6_HAL_Util_MODULES"; };
    class NR6_HAL_Leader_Objective_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "Objective (Legacy Obj1-Obj4 mapping)"; category = "NR6_HAL_Objectives_MODULES";
        isDisposable = 0;
        class Arguments: ArgumentsBaseUnits {
            class ObjType {
                displayName = "Objective"; typeName = "STRING";
                class values {
                    class Obj1 { name = "Objective 1"; value = "Obj1"; default = 1; };
                    class Obj2 { name = "Objective 2"; value = "Obj2"; };
                    class Obj3 { name = "Objective 3"; value = "Obj3"; };
                    class Obj4 { name = "Objective 4"; value = "Obj4"; };
                };
            };
        };
    };
    class NR6_HAL_Leader_SimpleObjective_Module: RAV_NR6_ModuleBase {
        scope = 2; displayName = "Objective (Simple Mode; RAV)"; category = "NR6_HAL_Objectives_MODULES";
        isDisposable = 0;
        class Arguments: ArgumentsBaseUnits {
            class RydHQ_TakenLeader {
                displayName = "Set Taken By Commander"; typeName = "STRING";
                class values {
                    class None { name = "None"; value = ""; default = 1; };
                    class A { name = "Leader A"; value = "LeaderHQ"; };
                    class B { name = "Leader B"; value = "LeaderHQB"; };
                    class C { name = "Leader C"; value = "LeaderHQC"; };
                    class D { name = "Leader D"; value = "LeaderHQD"; };
                    class E { name = "Leader E"; value = "LeaderHQE"; };
                    class F { name = "Leader F"; value = "LeaderHQF"; };
                    class G { name = "Leader G"; value = "LeaderHQG"; };
                    class H { name = "Leader H"; value = "LeaderHQH"; };
                };
            };
            class PatrolPoint { displayName = "Patrol Point (partial: imported as low-priority objective)"; typeName = "BOOL"; defaultValue = "False"; };
            class _ObjName { displayName = "Objective Title"; typeName = "STRING"; defaultValue = ""; };
            class objvalue { displayName = "Objective Value (1-10)"; typeName = "NUMBER"; defaultValue = "5"; };
        };
    };
    class NR6_HAL_Leader_NavalObjective_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Naval Objective (not yet supported)"; category = "NR6_HAL_Objectives_MODULES"; };
    class NR6_HAL_Leader_AmmoDepot_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Ammo Drop Ammo Depot (not yet mapped)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_Include_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Include Squads (RAV)"; category = "NR6_HAL_LEADER_MODULES"; };
    class NR6_HAL_Leader_Exclude_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Exclude Squads (RAV)"; category = "NR6_HAL_LEADER_MODULES"; };

    class NR6_HAL_Squad_AmmoDrop_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Ammo Drop (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_AOnly_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Attack Only (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_CargoOnly_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Transport Only (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_ROnly_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Recon Only (partial; passive AI sensor remains available)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_ExReammo_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Never Request Ammo (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_ExMedic_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Never Request Medic (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_ExRefuel_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Never Request Fuel (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_FirstToFight_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "First To Fight (RAV priority bias)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_RTBRRR_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Vehicles RTB Refuel/Rearm/Repair (not yet mapped)"; category = "NR6_HAL_Attributes_MODULES"; };
    class NR6_HAL_Squad_ExRepair_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Never Request Repairs (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_Garrison_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Set Garrison (RAV hold posture)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoAttack_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Attack Orders (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoCargo_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Transport Requests (partial)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoDef_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Defense Orders (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoReports_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Enemy Contact Reports (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_Unable_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Disable Tasking (RAV)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoRecon_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Recon Orders (partial)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_NoFlank_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "No Flanking Orders (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_SFBodyGuard_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Set As HQ Bodyguard (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_AlwaysKnownU_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Always Known Enemy (not supported: no omniscient intel)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_AlwaysUnKnownU_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Always Unknown Enemy (not yet mapped)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_RCAS_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Assign Close Air Support (not yet supported)"; category = "NR6_HAL_SProp_MODULES"; };
    class NR6_HAL_Squad_RCAP_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "Assign Combat Air Patrol (not yet supported)"; category = "NR6_HAL_SProp_MODULES"; };

    class NR6_HAL_BBLeader_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "High Commander (not yet supported)"; category = "NR6_HAL_BB_MODULES"; };
    class NR6_HAL_BBSettings_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "High Commander Settings (not yet supported)"; category = "NR6_HAL_BB_MODULES"; };
    class NR6_HAL_BBZone_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "High Commander Zone (not yet supported)"; category = "NR6_HAL_BB_MODULES"; };
    class NR6_HAL_BBLeader_Objective_Module: RAV_NR6_ModuleBase { scope = 2; displayName = "High Commander Objective (not yet supported)"; category = "NR6_HAL_BB_MODULES"; };
};
