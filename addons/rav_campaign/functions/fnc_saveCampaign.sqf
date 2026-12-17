/*
    Save a two-generation serialized snapshot to the server's missionProfileNamespace.
    Only strings/simple arrays/scalars are persisted. Requires server profile access.
*/
if (!isServer) exitWith {false};
if !(missionNamespace getVariable ["rav_campaign_enabled", false]) exitWith {false};
if !(isMissionProfileNamespaceLoaded) exitWith {false};

private _snapshot = [] call rav_fnc_buildCampaignSnapshot;
if (count _snapshot < 6) exitWith {false};
private _serialized = str _snapshot;
private _campaignId = missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"];
private _safeId = [_campaignId] call rav_fnc_sanitizeCampaignId;
private _key = format ["rav_campaign_%1", _safeId];
private _previous = missionProfileNamespace getVariable [_key, ""];
missionProfileNamespace setVariable [format ["%1_backup", _key], _previous];
missionProfileNamespace setVariable [_key, _serialized];
private _saved = saveMissionProfileNamespace;
if (_saved) then {
    missionNamespace setVariable ["rav_campaign_last_save_at", diag_tickTime];
    missionNamespace setVariable ["rav_campaign_last_save_status", "SAVED"];
} else {
    missionNamespace setVariable ["rav_campaign_last_save_status", "SAVE_FAILED"];
};
_saved
