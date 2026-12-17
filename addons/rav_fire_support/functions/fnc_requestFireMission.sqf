/*
    Queue a fire mission from a manually authorized position or a fresh,
    observer-side AI_SENSOR contact.
    [_id, _targetATL, _ammoType, _rounds, _priority, _ttl, _contactId, _dangerRadius, _requiresApproval]
        call rav_fnc_requestFireMission
    Call from rav_fnc_withCommanderInstance for the owning side.
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_target", [], [[]]],
    ["_ammoType", "", [""]],
    ["_rounds", 3, [0]],
    ["_priority", 50, [0]],
    ["_ttl", 180, [0]],
    ["_contactId", "", [""]],
    ["_dangerRadius", 250, [0]],
    ["_requiresApproval", false, [true]]
];
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];

if (_id isEqualTo "" || {_side isEqualTo sideUnknown} || {count _target < 2}) exitWith {false};
if (_rounds < 1 || {_rounds > 24} || {_ttl < 15} || {_dangerRadius < 50}) exitWith {false};
if !((_target select 0) isEqualType 0 && {(_target select 1) isEqualType 0}) exitWith {false};

private _contactValid = true;
if (_contactId isNotEqualTo "") then {
    private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
    private _index = _contacts findIf {
        (_x getOrDefault ["id", ""]) isEqualTo _contactId &&
        {(_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _side} &&
        {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
        {(_x getOrDefault ["expiresAt", 0]) > diag_tickTime} &&
        {(_x getOrDefault ["side", sideUnknown]) isNotEqualTo _side}
    };
    _contactValid = _index >= 0;
    if (_contactValid) then {_target = +((_contacts select _index) get "position");};
};
if (!_contactValid) exitWith {false};

private _missions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
if (count (_missions getOrDefault [_id, createHashMap]) > 0) exitWith {false};
if (count _missions >= 128) exitWith {false};

_missions set [_id, createHashMapFromArray [
    ["id", _id], ["side", _side], ["target", +_target],
    ["ammoType", _ammoType], ["roundsRequested", floor _rounds],
    ["priority", (_priority max 0) min 100],
    ["createdAt", diag_tickTime], ["updatedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + ((_ttl max 15) min 3600)],
    ["contactId", _contactId], ["dangerRadius", (_dangerRadius max 50) min 2000],
    ["requiresApproval", _requiresApproval],
    ["status", if (_requiresApproval) then {"WAIT_APPROVAL"} else {"QUEUED"}],
    ["batteryId", ""], ["roundsIssued", 0], ["failureReason", ""]
]];
missionNamespace setVariable ["rav_fire_missions", _missions];
true
