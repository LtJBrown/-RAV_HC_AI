/*
    Load and restore the configured campaign before commander decision cycles begin.
*/
if (!isServer) exitWith {false};
if !(missionNamespace getVariable ["rav_campaign_enabled", false]) exitWith {
    missionNamespace setVariable ["rav_campaign_bootstrap_complete", true];
    true
};

private _deadline = diag_tickTime + 20;
waitUntil {
    sleep 0.1;
    isMissionProfileNamespaceLoaded || {diag_tickTime >= _deadline}
};

if !(isMissionProfileNamespaceLoaded) exitWith {
    ["Campaign persistence disabled for this session: missionProfileNamespace did not finish loading."] call rav_fnc_log;
    missionNamespace setVariable ["rav_campaign_bootstrap_complete", true];
    false
};

private _campaignId = missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"];
private _safeId = [_campaignId] call rav_fnc_sanitizeCampaignId;
private _key = format ["rav_campaign_%1", _safeId];
private _serialized = missionProfileNamespace getVariable [_key, ""];
private _snapshot = [];
private _restored = false;

if (_serialized isEqualType "" && {_serialized isNotEqualTo ""}) then {
    try {
        _snapshot = parseSimpleArray _serialized;
    } catch {
        _snapshot = [];
        ["Primary campaign snapshot could not be parsed; checking the previous backup."] call rav_fnc_log;
    };

    if (_snapshot isEqualType [] && {count _snapshot >= 6}) then {
        _restored = [_snapshot] call rav_fnc_restoreCampaignSnapshot;
    };

    if (!_restored) then {
        private _backupSerialized = missionProfileNamespace getVariable [format ["%1_backup", _key], ""];
        private _backupSnapshot = [];
        if (_backupSerialized isEqualType "" && {_backupSerialized isNotEqualTo ""}) then {
            try {
                _backupSnapshot = parseSimpleArray _backupSerialized;
            } catch {
                _backupSnapshot = [];
            };
        };
        if (_backupSnapshot isEqualType [] && {count _backupSnapshot >= 6}) then {
            _restored = [_backupSnapshot] call rav_fnc_restoreCampaignSnapshot;
            if (_restored) then {
                _snapshot = _backupSnapshot;
                ["Restored campaign '%1' from the previous backup generation.", [_campaignId]] call rav_fnc_log;
            };
        };
    };
};

private _reconcile = call rav_fnc_reconcileCampaignAssets;
missionNamespace setVariable ["rav_campaign_reconcile_report", _reconcile];
if (_restored && {count _snapshot >= 8} && {(_snapshot param [0, 0, [0]]) >= 3}) then {
    [_snapshot param [7, [], [[]]]] call rav_fnc_restoreCampaignOperations;
};

missionNamespace setVariable ["rav_campaign_bootstrap_complete", true];

if (missionNamespace getVariable ["rav_campaign_save_on_end", true]) then {
    addMissionEventHandler ["Ended", {
        [] call rav_fnc_saveCampaign;
    }];
};
[] spawn rav_fnc_campaignLoop;

["Campaign persistence initialized for '%1'; restored=%2.", [_campaignId, _restored]] call rav_fnc_log;
true
