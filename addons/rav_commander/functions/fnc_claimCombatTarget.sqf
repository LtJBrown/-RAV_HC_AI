/*
    Creates or arbitrates a same-side combat target claim for one execution cycle.

    Claims are mission-local coordination records, not persistent target locks.
    Higher combined suitability/asset/request priority may take over a claim;
    the caller is responsible for clearing the superseded request's old order.

    [_claims, _targetId, _requestId, _assetId, _score, _role, _weaponClass]
        call rav_fnc_claimCombatTarget
*/
if (!isServer) exitWith {
    createHashMapFromArray [["claimed", false], ["reason", "SERVER_ONLY"], ["supersededRequestId", ""]]
};
params [
    ["_claims", createHashMap, [createHashMap]],
    ["_targetId", "", [""]],
    ["_requestId", "", [""]],
    ["_assetId", "", [""]],
    ["_score", -1e10, [0]],
    ["_role", "GENERAL", [""]],
    ["_weaponClass", "", [""]]
];
private _result = createHashMapFromArray [
    ["claimed", false], ["reason", "INVALID_CLAIM"], ["supersededRequestId", ""],
    ["previousScore", -1e10], ["claimScore", _score]
];
if (_targetId isEqualTo "" || {_requestId isEqualTo ""} || {_assetId isEqualTo ""} || {!(_claims isEqualType createHashMap)}) exitWith {_result};
private _existing = _claims getOrDefault [_targetId, createHashMap];
if (count _existing isEqualTo 0) exitWith {
    _claims set [_targetId, createHashMapFromArray [
        ["targetId", _targetId], ["requestId", _requestId], ["assetId", _assetId],
        ["score", _score], ["role", _role], ["weaponClass", _weaponClass],
        ["claimedAt", diag_tickTime]
    ]];
    _result set ["claimed", true];
    _result set ["reason", "NEW_CLAIM"];
    _result
};
private _existingRequestId = _existing getOrDefault ["requestId", ""];
private _existingScore = _existing getOrDefault ["score", -1e10];
_result set ["previousScore", _existingScore];
if (_existingRequestId isEqualTo _requestId) exitWith {
    _existing set ["score", _score max _existingScore];
    _existing set ["assetId", _assetId];
    _existing set ["role", _role];
    _existing set ["weaponClass", _weaponClass];
    _claims set [_targetId, _existing];
    _result set ["claimed", true];
    _result set ["reason", "CLAIM_RETAINED"];
    _result
};
if (_score > (_existingScore + 0.01)) exitWith {
    _claims set [_targetId, createHashMapFromArray [
        ["targetId", _targetId], ["requestId", _requestId], ["assetId", _assetId],
        ["score", _score], ["role", _role], ["weaponClass", _weaponClass],
        ["claimedAt", diag_tickTime]
    ]];
    _result set ["claimed", true];
    _result set ["reason", "HIGHER_PRIORITY_HANDOFF"];
    _result set ["supersededRequestId", _existingRequestId];
    _result
};
_result set ["reason", "CLAIMED_BY_BETTER_ASSET"];
_result
