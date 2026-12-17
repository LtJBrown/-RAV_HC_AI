#include "script_component.hpp"

class CfgPatches {
    class rav_campaign {
        name = "RAV HC AI - Persistent Battlefield";
        units[] = {"RAV_Campaign_Module"};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"A3_Modules_F", "rav_core", "rav_commander", "rav_editor"};
        author = "RAV HC AI Development";
        version = "3.7.1";
    };
};

class CfgFunctions {
    class rav {
        class campaign {
            file = "\z\rav\addons\campaign\functions";
            class campaignPreInit {preInit = 1;};
            class campaignModuleInit {};
            class sanitizeCampaignId {};
            class initializeCampaign {};
            class buildCampaignSnapshot {};
            class saveCampaign {};
            class restoreCampaignSnapshot {};
            class reconcileCampaignAssets {};
            class registerPersistentAsset {};
            class captureCampaignAssetState {};
            class restoreCampaignAssetState {};
            class captureCampaignOperations {};
            class restoreCampaignOperations {};
            class adjustCampaignResource {};
            class recordCampaignEvent {};
            class campaignLoop {};
            class resetCampaign {};
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class RAV_CAMPAIGN_MODULES: NO_CATEGORY {
        displayName = "RAV Campaign";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ArgumentsBaseUnits;
        class ModuleDescription;
    };

    class RAV_Campaign_Module: Module_F {
        scope = 2;
        displayName = "RAV Persistent Campaign";
        category = "RAV_CAMPAIGN_MODULES";
        function = "rav_fnc_campaignModuleInit";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;
        class Arguments: ArgumentsBaseUnits {
            class RAV_CampaignId {
                displayName = "Campaign ID";
                description = "Stable name for this campaign save. Reuse it to resume the same campaign.";
                typeName = "STRING";
                defaultValue = "RAV_CAMPAIGN";
            };
            class RAV_Enabled {
                displayName = "Enable Persistent Campaign";
                typeName = "BOOL";
                defaultValue = "True";
            };
            class RAV_SaveInterval {
                displayName = "Autosave Interval (seconds)";
                typeName = "NUMBER";
                defaultValue = "180";
            };
            class RAV_SaveOnEnd {
                displayName = "Save On Mission End";
                typeName = "BOOL";
                defaultValue = "True";
            };
        };
        class ModuleDescription: ModuleDescription {
            description = "Enables versioned server-profile persistence for strategic state, opted-in vehicle state, crew/loadouts, waypoints and resumable operation queues. Object handles are re-bound or recreated from stable IDs.";
            sync[] = {};
        };
    };
};
