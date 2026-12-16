/*
    Queue or refresh a reinforcement request.
    [_requestId,_objectiveId,_side,_priority,_role,_groups,_ttl]
        call rav_fnc_requestReinforcements;
*/
if (!isServer) exitWith {false};
params [
    ["_requestId", "", [""]],
    ["_objectiveId", "", [""]],
    ["_side", sideUnknown, [west]],
    ["_priority", 50, [0]],
    ["_role", "GENERAL", [""]],
    ["_groups", 1, [0]],
    ["_ttl", 900, [0]]
];
if (_requestId isEqualTo "" || {_objectiveId isEqualTo ""}) exitWith {false};
if !(_side in [west, east, resistance]) exitWith {false};
if (_groups < 1 || {_ttl < 30}) exitWith {false};

private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _objectiveIndex = _objectives findIf {
    (_x getOrDefault ["id", ""]) isEqualTo _objectiveId &&
    {(_x getOrDefault ["side", sideUnknown]) isEqualTo _side}
};
if (_objectiveIndex < 0) exitWith {false};

private _requests = missionNamespace getVariable ["rav_reinforcement_requests", createHashMap];
private _old = _requests getOrDefault [_requestId, createHashMap];
private _now = diag_tickTime;
_requests set [_requestId, createHashMapFromArray [
    ["id", _requestId], ["objectiveId", _objectiveId], ["side", _side],
    ["priority", (_priority max 0) min 100], ["role", toUpper _role],
    ["groupsRequested", floor (_groups min 20)],
    ["groupsDispatched", if (count _old > 0) then {_old getOrDefault ["groupsDispatched", 0]} else {0}],
    ["status", "OPEN"],
    ["createdAt", if (count _old > 0) then {_old getOrDefault ["createdAt", _now]} else {_now}],
    ["updatedAt", _now], ["expiresAt", _now + ((_ttl max 30) min 7200)]
]];
missionNamespace setVariable ["rav_reinforcement_requests", _requests];
true
