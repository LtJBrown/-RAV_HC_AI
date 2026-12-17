/*
    Shared campaign bootstrap flags. Persistence is opt-in through the Eden module.
*/
missionNamespace setVariable ["rav_campaign_enabled", false];
missionNamespace setVariable ["rav_campaign_id", "RAV_CAMPAIGN"];
missionNamespace setVariable ["rav_campaign_save_interval", 180];
missionNamespace setVariable ["rav_campaign_save_on_end", true];
missionNamespace setVariable ["rav_campaign_bootstrap_complete", false];
missionNamespace setVariable ["rav_campaign_schema_version", 3];
missionNamespace setVariable ["rav_campaign_assets", createHashMap];
missionNamespace setVariable ["rav_campaign_persistent_manifest", createHashMap];
true
