/*
    Unregisters an existing combined-arms support asset.
    An active request is released first; if the group is not local, removal is
    deferred until the support processor can safely restore its state. An
    unassigned non-local group returns false so the caller can retry on locality.

    [_assetId] call rav_fnc_unregisterCombatAsset
*/
if (!isServer) exitWith {false};
params [["_assetId", "", [""]]];
if (_assetId isEqualTo "") exitWith {false};
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _asset = _assets getOrDefault [_assetId, createHashMap];
if (count _asset isEqualTo 0) exitWith {false};
private _requestId = _asset getOrDefault ["requestId", ""];
if (_requestId isNotEqualTo "") then {
    [_requestId, "Asset unregistered by mission script", "UNREGISTERED"] call rav_fnc_releaseCombatSupport;
    _asset = _assets getOrDefault [_assetId, _asset];
    if ((_asset getOrDefault ["status", ""]) isEqualTo "RELEASE_PENDING") then {
        _asset set ["unregisterPending", true];
        _assets set [_assetId, _asset];
        missionNamespace setVariable ["rav_combat_assets", _assets];
        true
    } else {
        private _group = _asset getOrDefault ["group", grpNull];
        if (!isNull _group) then {
            _group setVariable ["rav_is_combat_asset", nil, true];
            _group setVariable ["rav_combat_asset_id", nil, true];
            _group setVariable ["rav_combat_asset_status", nil, true];
        };
        _assets deleteAt _assetId;
        missionNamespace setVariable ["rav_combat_assets", _assets];
        true
    }
} else {
    private _group = _asset getOrDefault ["group", grpNull];
    if (!isNull _group) then {
        if (!local _group) exitWith {false};
        [_group, true, _asset getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
        private _original = _asset getOrDefault ["originalPosture", []];
        if (count _original >= 4) then {
            _group setBehaviourStrong (_original select 0);
            _group setCombatMode (_original select 1);
            _group setSpeedMode (_original select 2);
            _group setFormation (_original select 3);
        };
        _group setVariable ["rav_is_combat_asset", nil, true];
        _group setVariable ["rav_combat_asset_id", nil, true];
        _group setVariable ["rav_combat_asset_status", nil, true];
    };
    _assets deleteAt _assetId;
    missionNamespace setVariable ["rav_combat_assets", _assets];
    true
}
