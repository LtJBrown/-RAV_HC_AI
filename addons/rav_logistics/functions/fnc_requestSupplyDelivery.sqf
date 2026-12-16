/*
    Queue a physical stock transfer between two registered supply points.
    [_id, _side, _sourcePointId, _destinationPointId, _category, _amount, _priority, _ttl]
        call rav_fnc_requestSupplyDelivery
    Uses an existing registered ground transport asset. No spawning or teleporting.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]], ["_side", sideUnknown, [west]],
    ["_sourceId", "", [""]], ["_destinationId", "", [""]],
    ["_category", "", [""]], ["_amount", 0, [0]],
    ["_priority", 50, [0]], ["_ttl", 3600, [0]]
];
_category = toUpper _category;
if (_id isEqualTo "" || {_side isEqualTo sideUnknown} || {_sourceId isEqualTo _destinationId} || {_sourceId isEqualTo ""} || {_destinationId isEqualTo ""} || {!(_category in ["AMMO", "FUEL", "REPAIR", "MEDICAL"])} || {_amount <= 0} || {_ttl <= 0}) exitWith {false};
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _source = _points getOrDefault [_sourceId, createHashMap];
private _destination = _points getOrDefault [_destinationId, createHashMap];
if (count _source isEqualTo 0 || {count _destination isEqualTo 0}) exitWith {false};
if ((_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE" || {(_destination getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) exitWith {false};
if ((_source get "side") isNotEqualTo _side || {(_destination get "side") isNotEqualTo _side}) exitWith {false};
private _requests = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
if (count (_requests getOrDefault [_id, createHashMap]) > 0) exitWith {false};
_requests set [_id, createHashMapFromArray [
    ["id", _id], ["side", _side], ["sourcePointId", _sourceId], ["destinationPointId", _destinationId],
    ["category", _category], ["amount", _amount], ["priority", _priority],
    ["status", "QUEUED"], ["createdAt", diag_tickTime], ["updatedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + _ttl], ["assetId", ""], ["waypointIndex", -1]
]];
missionNamespace setVariable ["rav_supply_deliveries", _requests];
true
