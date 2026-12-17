/*
    Server-side persistence smoke test. Saves one snapshot, reloads the serialized
    string and validates the schema without resetting or deleting campaign data.
*/
if (!isServer) exitWith {diag_log "[RAV TEST] Campaign persistence smoke must run on the server.";};
if !(missionNamespace getVariable ["rav_campaign_enabled", false]) exitWith {
    diag_log "[RAV TEST] SKIP: RAV Persistent Campaign module is not enabled.";
};
private _saved = [] call rav_fnc_saveCampaign;
if (!_saved) exitWith {diag_log "[RAV TEST] FAIL: campaign save returned false.";};
private _campaignId = missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"];
private _safeId = [_campaignId] call rav_fnc_sanitizeCampaignId;
private _key = format ["rav_campaign_%1", _safeId];
private _raw = missionProfileNamespace getVariable [_key, ""];
private _parsed = if (_raw isEqualType "" && {_raw isNotEqualTo ""}) then {parseSimpleArray _raw} else {[]};
if (count _parsed < 6 || {(_parsed param [0, 0, [0]]) isNotEqualTo 2}) exitWith {
    diag_log "[RAV TEST] FAIL: campaign snapshot did not round-trip as schema version 2.";
};
diag_log format ["[RAV TEST] PASS: campaign snapshot schema %1, side records %2, sector records %3.",
    _parsed select 0, count (_parsed select 3), count (_parsed select 4)];
