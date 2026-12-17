/*
    Explicit server-side reset of this campaign's profile save.
    Supply the exact configured campaign ID as a deliberate confirmation.
*/
if (!isServer) exitWith {false};
params [["_confirmation", "", [""]]];
private _campaignId = missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"];
if (_confirmation isNotEqualTo _campaignId) exitWith {
    ["Campaign reset rejected: pass the exact campaign ID as confirmation."] call rav_fnc_log;
    false
};
if !(isMissionProfileNamespaceLoaded) exitWith {false};
private _safeId = [_campaignId] call rav_fnc_sanitizeCampaignId;
private _key = format ["rav_campaign_%1", _safeId];
missionProfileNamespace setVariable [_key, nil];
missionProfileNamespace setVariable [format ["%1_backup", _key], nil];
saveMissionProfileNamespace
