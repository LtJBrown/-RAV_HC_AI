/*
    Releases a support request and restores its asset group when local.
    _terminalStatus may be RELEASED, COMPLETE, EXPIRED, CANCELLED, FAILED,
    or UNREGISTERED. Non-local cleanup is deferred as RELEASE_PENDING.

    [_requestId, _reason, _terminalStatus] call rav_fnc_releaseCombatSupport
*/
if (!isServer) exitWith {false};
params [
    ["_requestId", "", [""]],
    ["_reason", "Released by mission script", [""]],
    ["_terminalStatus", "RELEASED", [""]]
];
if (_requestId isEqualTo "") exitWith {false};
if !(_terminalStatus in ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"]) exitWith {false};
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _request = _requests getOrDefault [_requestId, createHashMap];
if (count _request isEqualTo 0) exitWith {false};
if ((_request getOrDefault ["status", ""]) in ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"]) exitWith {false};
private _assetId = _request getOrDefault ["assetId", ""];
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _asset = _assets getOrDefault [_assetId, createHashMap];
if (count _asset > 0) then {
    private _group = _asset getOrDefault ["group", grpNull];
    if (!isNull _group && {!local _group}) then {
        _request set ["status", "RELEASE_PENDING"];
        _request set ["releaseReason", _reason];
        _request set ["releaseTerminalStatus", _terminalStatus];
        _request set ["updatedAt", diag_tickTime];
        _asset set ["status", "RELEASE_PENDING"];
        _assets set [_assetId, _asset];
    } else {
        [_group, _request getOrDefault ["engagedOperator", objNull], _request getOrDefault ["engagedVehicle", objNull]] call rav_fnc_clearCombatSupportEngagement;
        {
            _request deleteAt _x;
        } forEach ["engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator", "engagedVehicle"];
        if (!isNull _group) then {
            [_group, true, _asset getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
            private _original = _asset getOrDefault ["originalPosture", []];
            if (count _original >= 4) then {
                _group setBehaviourStrong (_original select 0);
                _group setCombatMode (_original select 1);
                _group setSpeedMode (_original select 2);
                _group setFormation (_original select 3);
            };
            _group setVariable ["rav_combat_asset_status", "AVAILABLE", true];
            _group setVariable ["rav_combat_asset_request", nil, true];
        };
        private _vehicles = _asset getOrDefault ["vehicles", []];
        private _vehicleAlive = !(_asset getOrDefault ["requiresVehicle", false]) || {{!isNull _x && {alive _x}} count _vehicles > 0};
        private _nextAssetStatus = if (!isNull _group && {{alive _x} count units _group > 0} && {_vehicleAlive}) then {"AVAILABLE"} else {"LOST"};
        _asset set ["status", _nextAssetStatus];
        if (!isNull _group) then {_group setVariable ["rav_combat_asset_status", _nextAssetStatus, true]};
        _asset set ["requestId", ""];
        _asset set ["lastTaskPosition", []];
        _asset set ["lastTargetId", ""];
        _assets set [_assetId, _asset];
        if (_asset getOrDefault ["unregisterPending", false]) then {
            if (!isNull _group) then {
                _group setVariable ["rav_is_combat_asset", nil, true];
                _group setVariable ["rav_combat_asset_id", nil, true];
                _group setVariable ["rav_combat_asset_status", nil, true];
            };
            _assets deleteAt _assetId;
        };
        _request set ["status", _terminalStatus];
        _request set ["releaseReason", _reason];
        _request set ["releasedAt", diag_tickTime];
        _request set ["terminalAt", diag_tickTime];
        _request set ["assetId", ""];
    };
} else {
    {
        _request deleteAt _x;
    } forEach ["engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator", "engagedVehicle"];
    _request set ["status", _terminalStatus];
    _request set ["releaseReason", _reason];
    _request set ["releasedAt", diag_tickTime];
    _request set ["terminalAt", diag_tickTime];
    _request set ["assetId", ""];
};
_requests set [_requestId, _request];
missionNamespace setVariable ["rav_combat_assets", _assets];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
true
