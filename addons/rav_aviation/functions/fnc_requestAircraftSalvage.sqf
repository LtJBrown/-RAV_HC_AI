/*
    Queue a physical aircraft-wreck recovery and return to a registered salvage yard.
    [_missionId, _wreckId, _priority, _ttl] call rav_fnc_requestAircraftSalvage
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_wreckId", "", [""]],
    ["_priority", 50, [0]],
    ["_ttl", 1800, [0]]
];
private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
private _wreckRecord = _wrecks getOrDefault [_wreckId, createHashMap];
private _wreck = _wreckRecord getOrDefault ["wreck", objNull];
if (_id isEqualTo "" || {_wreckId isEqualTo ""} || {count _wreckRecord isEqualTo 0} || {isNull _wreck}) exitWith {false};
if ((_wreckRecord getOrDefault ["status", ""]) isNotEqualTo "AVAILABLE") exitWith {false};
if (_ttl < 120) exitWith {false};
private _requests = missionNamespace getVariable ["rav_aircraft_salvage_requests", createHashMap];
if (count (_requests getOrDefault [_id, createHashMap]) > 0 || {count _requests >= 64}) exitWith {false};
private _side = _wreckRecord getOrDefault ["side", sideUnknown];
if !(_side in [west, east, resistance]) exitWith {false};
_requests set [_id, createHashMapFromArray [
    ["id", _id], ["wreckId", _wreckId], ["side", _side],
    ["priority", (_priority max 0) min 100],
    ["createdAt", diag_tickTime], ["updatedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + ((_ttl max 120) min 14400)],
    ["status", "QUEUED"], ["recoveryAssetId", ""],
    ["failureReason", ""]
]];
_wreckRecord set ["status", "ASSIGNED"];
_wrecks set [_wreckId, _wreckRecord];
missionNamespace setVariable ["rav_aircraft_salvage_requests", _requests];
missionNamespace setVariable ["rav_aircraft_wrecks", _wrecks];
true
