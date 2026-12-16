/*
    Queue an AI group movement request.
    [_id, _side, _pickupATL, _destinationATL, _groups, _role, _ttl] call rav_fnc_requestTransport
    Positions are ATL arrays. Existing units and vehicles only; no spawning.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]], ["_side", sideUnknown, [west]],
    ["_pickup", [], [[]]], ["_destination", [], [[]]],
    ["_groups", [], [[]]], ["_role", "GENERAL", [""]],
    ["_ttl", 900, [0]]
];
if (_id isEqualTo "" || {_side isEqualTo sideUnknown} || {count _pickup < 2} || {count _destination < 2} || {count _groups isEqualTo 0} || {_ttl <= 0}) exitWith {false};
if ((_groups findIf {
    isNull _x || {!local _x} || {(side _x) isNotEqualTo _side} ||
    {{alive _x} count units _x isEqualTo 0} || {{isPlayer _x} count units _x > 0}
}) >= 0) exitWith {false};
private _passengerCount = 0;
{_passengerCount = _passengerCount + ({alive _x} count units _x)} forEach _groups;
private _requests = missionNamespace getVariable ["rav_transport_requests", createHashMap];
private _existing = _requests getOrDefault [_id, createHashMap];
if (count _existing > 0) exitWith {false};
_requests set [_id, createHashMapFromArray [
    ["id", _id], ["side", _side], ["pickup", +_pickup], ["destination", +_destination],
    ["groups", +_groups], ["role", toUpper _role], ["passengerCount", _passengerCount],
    ["status", "QUEUED"], ["createdAt", diag_tickTime], ["phaseStartedAt", diag_tickTime], ["expiresAt", diag_tickTime + _ttl],
    ["assetId", ""], ["lastUpdatedAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_transport_requests", _requests];
true
