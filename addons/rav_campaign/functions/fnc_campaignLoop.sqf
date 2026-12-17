/*
    Periodic server-side campaign autosave loop. Writes are bounded by the
    configured interval; never called every commander cycle.
*/
if (!isServer) exitWith {};
while {
    missionNamespace getVariable ["rav_campaign_enabled", false] &&
    {missionNamespace getVariable ["rav_campaign_bootstrap_complete", false]}
} do {
    private _interval = ((missionNamespace getVariable ["rav_campaign_save_interval", 180]) max 60) min 3600;
    sleep _interval;
    if (missionNamespace getVariable ["rav_campaign_enabled", false]) then {
        [] call rav_fnc_saveCampaign;
    };
};
