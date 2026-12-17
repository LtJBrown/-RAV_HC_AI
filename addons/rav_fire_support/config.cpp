#include "script_component.hpp"

class CfgPatches {
    class rav_fire_support {
        name = "RAV HC AI - Artillery and Fire Support";
        units[] = {"RAV_Artillery_Battery_Module"};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"A3_Modules_F", "rav_core", "rav_logistics"};
        author = "RAV HC AI Development";
        version = "3.5.0";
    };
};

class CfgFunctions {
    class rav {
        class fireSupport {
            file = "\z\rav\addons\fire_support\functions";
            class registerArtilleryBattery {};
            class unregisterArtilleryBattery {};
            class getArtilleryAmmoState {};
            class checkFireMissionSafety {};
            class registerArtilleryNoFireZone {};
            class unregisterArtilleryNoFireZone {};
            class requestFireMission {};
            class approveFireMission {};
            class abortFireMission {};
            class setCounterBatterySettings {};
            class processCounterBattery {};
            class processArtillery {};
            class artilleryModuleInit {};
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class RAV_FIRE_SUPPORT_MODULES: NO_CATEGORY {
        displayName = "RAV Fire Support";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ArgumentsBaseUnits;
        class ModuleDescription;
    };

    class RAV_Artillery_Battery_Module: Module_F {
        scope = 2;
        displayName = "RAV Artillery Battery";
        category = "RAV_FIRE_SUPPORT_MODULES";
        function = "rav_fnc_artilleryModuleInit";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        class Arguments: ArgumentsBaseUnits {
            class RAV_AssetId {
                displayName = "Battery ID";
                typeName = "STRING";
                defaultValue = "";
            };
            class RAV_Priority {
                displayName = "Fire Support Priority (0-100)";
                typeName = "NUMBER";
                defaultValue = "50";
            };
            class RAV_MinimumReserve {
                displayName = "Minimum Rounds To Retain";
                typeName = "NUMBER";
                defaultValue = "2";
            };
            class RAV_MaxRange {
                displayName = "Maximum Mission Range (m)";
                typeName = "NUMBER";
                defaultValue = "20000";
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize an existing server-local AI-operated artillery vehicle or mortar. RAV does not spawn guns or ammunition.";
            sync[] = {"AnyVehicle"};
        };
    };
};
