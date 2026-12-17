#include "script_component.hpp"

class CfgPatches {
    class rav_aviation {
        name = "RAV HC AI - Aviation Warfare";
        units[] = {
            "RAV_Air_Asset_Module",
            "RAV_Landing_Zone_Module",
            "RAV_Airspace_Restriction_Module"
        };
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"A3_Modules_F", "rav_core", "rav_transport", "rav_logistics"};
        author = "RAV HC AI Development";
        version = "3.6.1";
    };
};

class CfgFunctions {
    class rav {
        class aviation {
            file = "\z\rav\addons\aviation\functions";
            class registerAirAsset {};
            class registerAircraftWreck {};
            class unregisterAircraftWreck {};
            class registerAircraftRecoveryAsset {};
            class requestAircraftSalvage {};
            class processAircraftSalvage {};
            class unregisterAirAsset {};
            class registerLandingZone {};
            class isLandingZoneValid {};
            class registerAirspaceZone {};
            class unregisterAirspaceZone {};
            class requestAirMission {};
            class abortAirMission {};
            class getAirAssetReadiness {};
            class checkAirspaceSafety {};
            class processAirMissions {};
            class clearAirMissionWaypoints {};
            class airAssetModuleInit {};
            class landingZoneModuleInit {};
            class airspaceModuleInit {};
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class RAV_AVIATION_MODULES: NO_CATEGORY {
        displayName = "RAV Aviation";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ArgumentsBaseUnits;
        class ModuleDescription;
    };

    class RAV_Air_Asset_Module: Module_F {
        scope = 2;
        displayName = "RAV Aircraft Asset";
        category = "RAV_AVIATION_MODULES";
        function = "rav_fnc_airAssetModuleInit";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        class Arguments: ArgumentsBaseUnits {
            class RAV_AssetId {
                displayName = "Aircraft Asset ID";
                typeName = "STRING";
                defaultValue = "";
            };
            class RAV_Role {
                displayName = "Aircraft Role";
                typeName = "STRING";
                class values {
                    class Multi {name = "Multi-role"; value = "MULTI"; default = 1;};
                    class Transport {name = "Transport"; value = "TRANSPORT";};
                    class Casevac {name = "CASEVAC"; value = "CASEVAC";};
                    class CAS {name = "Close Air Support"; value = "CAS";};
                    class ISR {name = "ISR"; value = "ISR";};
                    class CAP {name = "Combat Air Patrol"; value = "CAP";};
                    class Recovery {name = "Recovery / RTB"; value = "RECOVERY";};
                };
            };
            class RAV_Priority {
                displayName = "Priority (0-100)";
                typeName = "NUMBER";
                defaultValue = "50";
            };
            class RAV_Capacity {
                displayName = "Passenger Capacity (-1 = automatic)";
                typeName = "NUMBER";
                defaultValue = "-1";
            };
            class RAV_MinFuel {
                displayName = "Minimum Fuel Fraction";
                typeName = "NUMBER";
                defaultValue = "0.25";
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Synchronize an existing AI-controlled aircraft. RAV does not spawn aircraft or teleport passengers.";
            sync[] = {"AnyVehicle"};
        };
    };

    class RAV_Landing_Zone_Module: Module_F {
        scope = 2;
        displayName = "RAV Landing Zone / Airbase";
        category = "RAV_AVIATION_MODULES";
        function = "rav_fnc_landingZoneModuleInit";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        class Arguments: ArgumentsBaseUnits {
            class RAV_ZoneId {displayName = "Landing Zone ID"; typeName = "STRING"; defaultValue = "";};
            class RAV_Side {
                displayName = "Owning Side";
                typeName = "STRING";
                class values {
                    class West {name = "BLUFOR"; value = "west"; default = 1;};
                    class East {name = "OPFOR"; value = "east";};
                    class Resistance {name = "INDEPENDENT"; value = "resistance";};
                };
            };
            class RAV_Radius {displayName = "Landing Zone Radius (m)"; typeName = "NUMBER"; defaultValue = "100";};
            class RAV_FixedWing {displayName = "Suitable For Fixed-Wing"; typeName = "BOOL"; defaultValue = "False";};
        };
        class ModuleDescription: ModuleDescription {
            description = "Defines an existing airfield, helipad or prepared landing zone. The module does not create landing surfaces.";
            sync[] = {};
        };
    };

    class RAV_Airspace_Restriction_Module: Module_F {
        scope = 2;
        displayName = "RAV No-Fly Zone";
        category = "RAV_AVIATION_MODULES";
        function = "rav_fnc_airspaceModuleInit";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        class Arguments: ArgumentsBaseUnits {
            class RAV_ZoneId {displayName = "Restriction ID"; typeName = "STRING"; defaultValue = "";};
            class RAV_Radius {displayName = "No-Fly Radius (m)"; typeName = "NUMBER"; defaultValue = "500";};
            class RAV_MinAltitude {displayName = "Minimum Altitude AGL (m)"; typeName = "NUMBER"; defaultValue = "0";};
            class RAV_MaxAltitude {displayName = "Maximum Altitude AGL (m)"; typeName = "NUMBER"; defaultValue = "3000";};
        };
        class ModuleDescription: ModuleDescription {
            description = "Defines a shared circular no-fly volume used by RAV air mission allocation and route safety checks.";
            sync[] = {};
        };
    };
};
