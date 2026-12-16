/*
    Register an existing server-local AI group as a reinforcement reserve.
    [_id, _group, _side, _role, _priority] call rav_fnc_registerReserve;
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_group", grpNull, [grpNull]],
    ["_side", sideUnknown, [west]],
    ["_role", "GENERAL", [""]],
    ["_priority", 50, [0]]
];
if (_id isEqualTo "" || {isNull _group}) exitWith {false};
if !(_side in [west, east, resistance]) exitWith {false};
if !(local _group) exitWith {false};
if ({isPlayer _x} count units _group > 0) exitWith {false};
if ({alive _x} count units _group isEqualTo 0) exitWith {false};
if (_group getVariable ["rav_is_combat_asset", false]) exitWith {false};
if !(side _group isEqualTo _side) exitWith {false};

private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
if (count (_reserves getOrDefault [_id, createHashMap]) > 0) exitWith {false};

_group setVariable ["rav_is_reserve", true, true];
_group setVariable ["rav_reserve_id", _id, true];
_group setVariable ["rav_reserve_status", "AVAILABLE", true];
_reserves set [_id, createHashMapFromArray [
    ["id", _id], ["group", _group], ["side", _side],
    ["role", toUpper _role], ["priority", (_priority max 0) min 100],
    ["status", "AVAILABLE"], ["registeredAt", diag_tickTime],
    ["requestId", ""], ["objectiveId", ""]
]];
missionNamespace setVariable ["rav_reinforcement_reserves", _reserves];
true
