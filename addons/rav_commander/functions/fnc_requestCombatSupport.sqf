/*
    Queues a side-owned support request for a registered combat asset.
    Role values: ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, GENERAL.

    [_requestId, _objectiveId, _role, _targetPosition, _contactId, _priority, _ttl]
        call rav_fnc_requestCombatSupport

    _targetPosition must be the mission's known/last-known intelligence position.
    The function never searches for or reads a hidden hostile entity position.
*/
if (!isServer) exitWith {false};
params [
    ["_requestId", "", [""]],
    ["_objectiveId", "", [""]],
    ["_role", "GENERAL", [""]],
    ["_targetPosition", [], [[]]],
    ["_contactId", "", [""]],
    ["_priority", 50, [0]],
    ["_ttl", 1800, [0]]
];
_role = toUpper _role;
if (_requestId isEqualTo "" || {_objectiveId isEqualTo ""} || {!(_role in ["ARMOR", "ANTI_ARMOR", "ANTI_AIR", "MECHANIZED", "GENERAL"])} || {_ttl <= 0}) exitWith {false};
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _objectiveIndex = _objectives findIf {
    (_x getOrDefault ["id", ""]) isEqualTo _objectiveId &&
    {(_x getOrDefault ["status", "active"]) isEqualTo "active"}
};
if (_objectiveIndex < 0) exitWith {false};
private _objective = _objectives select _objectiveIndex;
private _side = _objective getOrDefault ["side", sideUnknown];
if !(_side in [west, east, resistance]) exitWith {false};
private _position = if (count _targetPosition >= 2) then {+_targetPosition} else {+(_objective get "position")};
if (count _position < 2 || {!((_position select 0) isEqualType 0 && {(_position select 1) isEqualType 0})}) exitWith {false};
if (count _position < 3) then {_position pushBack 0};

private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _existing = _requests getOrDefault [_requestId, createHashMap];
if (count _existing > 0) exitWith {
    private _status = _existing getOrDefault ["status", "UNKNOWN"];
    if (_status in ["QUEUED", "DEPLOYING", "ON_STATION", "WAIT_LOCALITY"]) then {
        _existing set ["targetPosition", _position];
        _existing set ["targetContactId", _contactId];
        _existing set ["priority", ((_existing getOrDefault ["priority", _priority]) max _priority) min 100];
        _existing set ["updatedAt", diag_tickTime];
        _requests set [_requestId, _existing];
        missionNamespace setVariable ["rav_combat_support_requests", _requests];
        true
    } else {
        private _autoRetry = (_existing getOrDefault ["source", ""]) isEqualTo "INTELLIGENCE" && {_status in ["EXPIRED", "FAILED", "RELEASED", "COMPLETE"]};
        if (!_autoRetry) exitWith {false};
        _existing set ["targetPosition", _position];
        _existing set ["targetContactId", _contactId];
        _existing set ["priority", (_priority max 0) min 100];
        _existing set ["status", "QUEUED"];
        _existing set ["assetId", ""];
        _existing set ["taskPosition", []];
        _existing set ["lastReferenceTargetPosition", []];
        _existing set ["createdAt", diag_tickTime];
        _existing set ["updatedAt", diag_tickTime];
        _existing set ["expiresAt", diag_tickTime + ((_ttl max 60) min 14400)];
        _existing deleteAt "terminalAt";
        _existing deleteAt "releasedAt";
        _existing deleteAt "failureReason";
        _requests set [_requestId, _existing];
        missionNamespace setVariable ["rav_combat_support_requests", _requests];
        true
    }
};
if (count _requests >= 256) exitWith {false};

_requests set [_requestId, createHashMapFromArray [
    ["id", _requestId], ["objectiveId", _objectiveId], ["side", _side],
    ["role", _role], ["targetPosition", _position], ["targetContactId", _contactId],
    ["priority", (_priority max 0) min 100], ["status", "QUEUED"],
    ["createdAt", diag_tickTime], ["updatedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + ((_ttl max 60) min 14400)],
    ["assetId", ""], ["taskPosition", []], ["source", "MISSION"]
]];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
true
