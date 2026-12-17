/*
    Eden Module_F callback. Configures opt-in campaign persistence before startup.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};
private _campaignId = _logic getVariable ["RAV_CampaignId", "RAV_CAMPAIGN"];
if (_campaignId isEqualTo "") then {_campaignId = "RAV_CAMPAIGN";};
missionNamespace setVariable ["rav_campaign_id", _campaignId];
missionNamespace setVariable ["rav_campaign_enabled", _logic getVariable ["RAV_Enabled", true]];
missionNamespace setVariable ["rav_campaign_save_interval", ((_logic getVariable ["RAV_SaveInterval", 180]) max 60) min 3600];
missionNamespace setVariable ["rav_campaign_save_on_end", _logic getVariable ["RAV_SaveOnEnd", true]];
["Eden campaign module applied: id=%1, enabled=%2, interval=%3.", [
    _campaignId,
    missionNamespace getVariable ["rav_campaign_enabled", false],
    missionNamespace getVariable ["rav_campaign_save_interval", 180]
]] call rav_fnc_log;
true
