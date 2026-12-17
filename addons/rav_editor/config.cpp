#include "script_component.hpp"

class CfgPatches {
    class rav_editor {
        name = "RAV HC AI - Eden Modules";
        units[] = {
            "RAV_Core_Module",
            "RAV_Commander_Settings_Module",
            "RAV_Commander_Module",
            "RAV_Objective_Module",
            "RAV_Group_Control_Module",
            "RAV_Combat_Asset_Module",
            "RAV_Reserve_Module",
            "RAV_Transport_Module",
            "RAV_Supply_Point_Module",
            "RAV_Strategic_Doctrine_Module",
            "RAV_Sector_Module"
        };
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {
            "A3_Modules_F",
            "rav_core",
            "rav_commander",
            "rav_reinforcements",
            "rav_transport",
            "rav_logistics"
        };
        author = "RAV HC AI Development";
        version = "3.4.0";
    };
};

class CfgFunctions {
    class rav {
        class editor {
            file = "\z\rav\addons\editor\functions";
            class editorPreInit { preInit = 1; };
            class editorPostInit { postInit = 1; };
            class editorInitModule {};
            class applyEditorModule {};
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class RAV_COMMAND_MODULES: NO_CATEGORY {
        displayName = "RAV Command & Control";
    };
    class RAV_FORCE_MODULES: NO_CATEGORY {
        displayName = "RAV Force Management";
    };
    class RAV_LOGISTICS_MODULES: NO_CATEGORY {
        displayName = "RAV Logistics";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ArgumentsBaseUnits;
        class ModuleDescription;
    };

    class RAV_Module_Base: Module_F {
        scope = 1;
        displayName = "RAV Module Base";
        function = "rav_fnc_editorInitModule";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        category = "RAV_COMMAND_MODULES";
        class Arguments: ArgumentsBaseUnits {};
        class ModuleDescription: ModuleDescription {
            description = "Native RAV HC AI mission module.";
            sync[] = {"AnyBrain", "AnyVehicle"};
            class AnyBrain {
                description = "Synchronize an AI unit; RAV resolves its group.";
                displayName = "AI unit";
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
                synced[] = {"AnyBrain"};
            };
            class AnyVehicle {
                description = "Synchronize an existing vehicle.";
                displayName = "Vehicle";
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
                synced[] = {"AnyVehicle"};
            };
        };
    };

    class RAV_Core_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Core";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "CORE";
        class Arguments: ArgumentsBaseUnits {
            class RAV_Enabled {
                displayName = "Enable RAV AI";
                description = "Allows the server-side RAV scheduler to run.";
                typeName = "BOOL";
                defaultValue = "True";
            };
            class RAV_StartupDelay {
                displayName = "Startup Delay (seconds)";
                description = "Delay before the first RAV commander cycle.";
                typeName = "NUMBER";
                defaultValue = "0";
            };
        };
    };

    class RAV_Commander_Settings_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Commander Settings";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "COMMANDER_SETTINGS";
        class Arguments: ArgumentsBaseUnits {
            class RAV_Side {
                displayName = "Commander Side";
                typeName = "STRING";
                class values {
                    class West { name = "BLUFOR"; value = "west"; default = 1; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_CycleInterval {
                displayName = "Commander Cycle Interval (seconds)";
                description = "Cycle interval for the selected side commander; clamped to 5-300 seconds.";
                typeName = "NUMBER";
                defaultValue = "15";
            };
            class RAV_StartupDelay {
                displayName = "Side Startup Delay (seconds)";
                typeName = "NUMBER";
                defaultValue = "0";
            };
            class RAV_Debug {
                displayName = "Enable Debug Output For This Side";
                typeName = "BOOL";
                defaultValue = "False";
            };
        };
    };

    class RAV_Commander_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Independent Side Commander";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "COMMANDER";
        class Arguments: ArgumentsBaseUnits {
            class RAV_Side {
                displayName = "Controlled Side";
                typeName = "STRING";
                class values {
                    class West { name = "BLUFOR"; value = "west"; default = 1; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_Callsign {
                displayName = "Commander Callsign";
                typeName = "STRING";
                defaultValue = "RAV HQ";
            };
            class RAV_Enabled {
                displayName = "Enable This Side";
                typeName = "BOOL";
                defaultValue = "True";
            };
        };
    };

    class RAV_Objective_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Objective";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "OBJECTIVE";
        class Arguments: ArgumentsBaseUnits {
            class RAV_ObjectiveId {
                displayName = "Objective ID";
                description = "Unique mission-wide ID; leave blank for an automatically generated ID.";
                typeName = "STRING";
                defaultValue = "";
            };
            class RAV_Side {
                displayName = "Objective Side";
                typeName = "STRING";
                class values {
                    class West { name = "BLUFOR"; value = "west"; default = 1; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_Priority {
                displayName = "Priority (0-100)";
                typeName = "NUMBER";
                defaultValue = "50";
            };
            class RAV_MaxGroups {
                displayName = "Maximum Assigned Groups";
                typeName = "NUMBER";
                defaultValue = "2";
            };
            class RAV_MaxDistance {
                displayName = "Maximum Assignment Distance (m)";
                typeName = "NUMBER";
                defaultValue = "10000";
            };
            class RAV_CompletionRadius {
                displayName = "Arrival Radius (m)";
                typeName = "NUMBER";
                defaultValue = "100";
            };
            class RAV_DefenseRadius {
                displayName = "Defensive Ring Radius (m)";
                typeName = "NUMBER";
                defaultValue = "150";
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Creates a RAV objective at the module's map position. The objective is used by the existing RAV tactical assessment and assignment pipeline.";
            sync[] = {};
        };
    };

    class RAV_Group_Control_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Group Tasking Control";
        category = "RAV_FORCE_MODULES";
        RAV_moduleType = "GROUP_CONTROL";
        class Arguments: ArgumentsBaseUnits {
            class RAV_TaskMode {
                displayName = "Autonomous Tasking";
                typeName = "STRING";
                class values {
                    class Auto { name = "Allow RAV tasking"; value = "AUTO"; default = 1; };
                    class Exclude { name = "Exclude from RAV tasking"; value = "EXCLUDE"; };
                };
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize one or more AI units. Excluded groups are not assigned new RAV objectives; any current RAV assignment is released.";
            sync[] = {"AnyBrain"};
        };
    };

    class RAV_Combat_Asset_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Combat Support Asset";
        category = "RAV_FORCE_MODULES";
        RAV_moduleType = "COMBAT_ASSET";
        class Arguments: ArgumentsBaseUnits {
            class RAV_AssetId { displayName = "Asset ID"; typeName = "STRING"; defaultValue = ""; };
            class RAV_Role {
                displayName = "Combat Role";
                typeName = "STRING";
                class values {
                    class Armor { name = "Armor"; value = "ARMOR"; default = 1; };
                    class AntiArmor { name = "Anti-Armor"; value = "ANTI_ARMOR"; };
                    class AntiAir { name = "Anti-Air"; value = "ANTI_AIR"; };
                    class Mechanized { name = "Mechanized"; value = "MECHANIZED"; };
                    class General { name = "General"; value = "GENERAL"; };
                };
            };
            class RAV_Priority { displayName = "Priority (0-100)"; typeName = "NUMBER"; defaultValue = "50"; };
            class RAV_EngagementRange { displayName = "Engagement Range (m)"; typeName = "NUMBER"; defaultValue = "1800"; };
            class RAV_AmmoReserve { displayName = "Ammunition Reserve (rounds; -1 = role default)"; typeName = "NUMBER"; defaultValue = "-1"; };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize an AI unit from the combat crew group. Vehicle roles require an existing crewed vehicle.";
            sync[] = {"AnyBrain"};
        };
    };

    class RAV_Reserve_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Reinforcement Reserve";
        category = "RAV_FORCE_MODULES";
        RAV_moduleType = "RESERVE";
        class Arguments: ArgumentsBaseUnits {
            class RAV_ReserveId { displayName = "Reserve ID"; typeName = "STRING"; defaultValue = ""; };
            class RAV_Side {
                displayName = "Reserve Side";
                typeName = "STRING";
                class values {
                    class Auto { name = "Use group side"; value = "AUTO"; default = 1; };
                    class West { name = "BLUFOR"; value = "west"; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_Role { displayName = "Reserve Role"; typeName = "STRING"; defaultValue = "GENERAL"; };
            class RAV_Priority { displayName = "Dispatch Priority (0-100)"; typeName = "NUMBER"; defaultValue = "50"; };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize an AI unit from an existing reserve group. RAV does not spawn reserve units.";
            sync[] = {"AnyBrain"};
        };
    };

    class RAV_Transport_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Ground Transport Asset";
        category = "RAV_FORCE_MODULES";
        RAV_moduleType = "TRANSPORT";
        class Arguments: ArgumentsBaseUnits {
            class RAV_Role { displayName = "Transport Role"; typeName = "STRING"; defaultValue = "GENERAL"; };
            class RAV_Capacity { displayName = "Passenger Capacity (-1 = automatic)"; typeName = "NUMBER"; defaultValue = "-1"; };
            class RAV_Priority { displayName = "Priority (0-100)"; typeName = "NUMBER"; defaultValue = "50"; };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize an existing crewed ground vehicle. RAV registers the current vehicle and crew; it does not create transport assets.";
            sync[] = {"AnyVehicle"};
        };
    };

    class RAV_Supply_Point_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Supply Point";
        category = "RAV_LOGISTICS_MODULES";
        RAV_moduleType = "SUPPLY_POINT";
        class Arguments: ArgumentsBaseUnits {
            class RAV_SupplyId { displayName = "Supply Point ID"; typeName = "STRING"; defaultValue = ""; };
            class RAV_Side {
                displayName = "Supply Point Side";
                typeName = "STRING";
                class values {
                    class West { name = "BLUFOR"; value = "west"; default = 1; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_AmmoStock { displayName = "Initial AMMO Stock"; typeName = "NUMBER"; defaultValue = "0"; };
            class RAV_FuelStock { displayName = "Initial FUEL Stock"; typeName = "NUMBER"; defaultValue = "0"; };
            class RAV_RepairStock { displayName = "Initial REPAIR Stock"; typeName = "NUMBER"; defaultValue = "0"; };
            class RAV_MedicalStock { displayName = "Initial MEDICAL Stock"; typeName = "NUMBER"; defaultValue = "0"; };
        };
        class ModuleDescription: ModuleDescription {
            description = "Creates a logical RAV supply ledger at this map position. Stock is inventory accounting; it does not create physical cargo objects.";
            sync[] = {};
        };
    };

    class RAV_Strategic_Doctrine_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Strategic Doctrine";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "DOCTRINE";
        class Arguments: ArgumentsBaseUnits {
            class RAV_Side {
                displayName = "Commander Side";
                typeName = "STRING";
                class values {
                    class West { name = "BLUFOR"; value = "west"; default = 1; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
            class RAV_Doctrine {
                displayName = "Strategic Doctrine";
                typeName = "STRING";
                class values {
                    class Auto { name = "Adaptive / Automatic"; value = "AUTO"; default = 1; };
                    class Offensive { name = "Offensive"; value = "OFFENSIVE"; };
                    class Defensive { name = "Defensive"; value = "DEFENSIVE"; };
                    class Balanced { name = "Balanced"; value = "BALANCED"; };
                };
            };
            class RAV_ReservePercent {
                displayName = "Reserve Groups To Retain (%)";
                description = "Minimum share of registered reserves to keep available during normal operations. Critical force collapse can override this floor.";
                typeName = "NUMBER";
                defaultValue = "25";
            };
            class RAV_MinimumReserves {
                displayName = "Minimum Reserve Groups To Retain";
                typeName = "NUMBER";
                defaultValue = "0";
            };
        };
    };

    class RAV_Sector_Module: RAV_Module_Base {
        scope = 2;
        displayName = "RAV Strategic Sector";
        category = "RAV_COMMAND_MODULES";
        RAV_moduleType = "SECTOR";
        class Arguments: ArgumentsBaseUnits {
            class RAV_SectorId { displayName = "Sector ID"; typeName = "STRING"; defaultValue = ""; };
            class RAV_Radius { displayName = "Control Radius (m)"; typeName = "NUMBER"; defaultValue = "800"; };
            class RAV_Priority { displayName = "Strategic Priority (0-100)"; typeName = "NUMBER"; defaultValue = "50"; };
            class RAV_CaptureDuration { displayName = "Capture Time (seconds)"; typeName = "NUMBER"; defaultValue = "120"; };
            class RAV_InitialOwner {
                displayName = "Initial Owner";
                typeName = "STRING";
                class values {
                    class Neutral { name = "Neutral"; value = "neutral"; default = 1; };
                    class West { name = "BLUFOR"; value = "west"; };
                    class East { name = "OPFOR"; value = "east"; };
                    class Resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Defines a shared territory-control zone. Ownership is authoritative world state; each side commander maintains its own strategic picture and frontline view.";
            sync[] = {};
        };
    };

};
