/*
    Queue an air mission using existing aircraft and AI passenger groups.
    [
      _id, _type, _pickupATL, _destinationATL, _targetATL,
      _contactId, _groups, _priority, _ttl, _stationDuration
    ] call rav_fnc_requestAirMission

    Types: TRANSPORT, CASEVAC, CAS, ISR, CAP, RECOVERY.
    CAS/ISR/CAP require a fresh observer-side AI_SENSOR contact.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_type", "", [""]],
    ["_pickup", [], [[]]],
    ["_destination", [], [[]]],
    ["_target", [], [[]]],
    ["_contactId", "", [""]],
    ["_groups", [], [[]]],
    ["_priority", 50, [0]],
    ["_ttl", 1800, [0]],
    ["_stationDuration", 300, [0]]
];
_type = toUpper _type;
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
if (
    _id isEqualTo "" || {_side isEqualTo sideUnknown} ||
    {!(_type in ["TRANSPORT", "CASEVAC", "CAS", "ISR", "CAP", "RECOVERY"])} ||
    {_ttl < 30}
) exitWith {false};

private _transportValid = true;
if (_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]) then {
    _transportValid = count _pickup >= 2 && {count _destination >= 2} && {count _groups > 0};
    if (_transportValid) then {
        _transportValid = (_groups findIf {
            isNull _x || {!local _x} || {side _x isNotEqualTo _side} ||
            {{alive _x} count units _x isEqualTo 0} ||
            {{isPlayer _x} count units _x > 0}
        }) < 0;
    };
};
if (!_transportValid) exitWith {false};

private _targetValid = true;
if (_type in ["CAS", "ISR", "CAP"]) then {
    _targetValid = count _target >= 2 && {_contactId isNotEqualTo ""};
    if (_targetValid) then {
        private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
        private _index = _contacts findIf {
            (_x getOrDefault ["id", ""]) isEqualTo _contactId &&
            {(_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _side} &&
            {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
            {(_x getOrDefault ["expiresAt", 0]) > diag_tickTime} &&
            {(_x getOrDefault ["side", sideUnknown]) isNotEqualTo _side}
        };
        _targetValid = _index >= 0;
        if (_targetValid) then {_target = +((_contacts select _index) get "position");};
    };
};
if (!_targetValid) exitWith {false};

private _missions = missionNamespace getVariable ["rav_air_missions", createHashMap];
if (count (_missions getOrDefault [_id, createHashMap]) > 0 || {count _missions >= 128}) exitWith {false};
_missions set [_id, createHashMapFromArray [
    ["id", _id], ["type", _type], ["side", _side],
    ["pickup", +_pickup], ["destination", +_destination], ["target", +_target],
    ["contactId", _contactId], ["groups", +_groups],
    ["passengers", []], ["priority", (_priority max 0) min 100],
    ["createdAt", diag_tickTime], ["updatedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + ((_ttl max 30) min 14400)],
    ["stationDuration", (_stationDuration max 30) min 7200],
    ["status", "QUEUED"], ["assetId", ""], ["phaseStartedAt", diag_tickTime],
    ["failureReason", ""], ["partialLoad", false]
]];
missionNamespace setVariable ["rav_air_missions", _missions];
true
