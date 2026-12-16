/*
    Applies one bounded group-level tactical posture to a server-local AI group.
    Original group settings are captured once and restored when the assignment
    is released or cancelled. Repeated calls with the same posture are inert.

    [_group, "ATTACK"] call rav_fnc_applyTacticalPosture;
    [_group, "", true] call rav_fnc_applyTacticalPosture; // restore originals
*/
if (!isServer) exitWith {false};
params [
    ["_group", grpNull],
    ["_posture", "HOLD", [""]],
    ["_restore", false, [false]],
    ["_operationRole", "", [""]]
];
if (isNull _group || {!local _group} || {{alive _x} count units _group isEqualTo 0}) exitWith {false};

if (_restore) exitWith {
    private _original = _group getVariable ["rav_commander_original_posture", []];
    if (count _original >= 4) then {
        _group setBehaviourStrong (_original select 0);
        _group setCombatMode (_original select 1);
        _group setSpeedMode (_original select 2);
        _group setFormation (_original select 3);
    };
    _group setVariable ["rav_commander_original_posture", nil];
    _group setVariable ["rav_commander_applied_posture", nil];
    true
};

if !(_posture in ["DEFEND", "REINFORCE", "ATTACK", "HOLD"]) exitWith {false};
private _appliedKey = format ["%1:%2", _posture, _operationRole];
if ((_group getVariable ["rav_commander_applied_posture", ""]) isEqualTo _appliedKey) exitWith {true};

if (count (_group getVariable ["rav_commander_original_posture", []]) < 4) then {
    _group setVariable ["rav_commander_original_posture", [
        combatBehaviour _group,
        combatMode _group,
        speedMode _group,
        formation _group
    ]];
};

private _settings = if (_posture isEqualTo "ATTACK") then {
    switch (_operationRole) do {
        case "SUPPORT": { ["AWARE", "YELLOW", "LIMITED", "WEDGE"] };
        case "RESERVE": { ["AWARE", "YELLOW", "NORMAL", "WEDGE"] };
        default { ["AWARE", "RED", "FULL", "LINE"] };
    }
} else {
    switch (_posture) do {
        case "DEFEND": { ["AWARE", "YELLOW", "LIMITED", "WEDGE"] };
        case "REINFORCE": { ["AWARE", "YELLOW", "NORMAL", "WEDGE"] };
        default { ["AWARE", "YELLOW", "LIMITED", "WEDGE"] };
    }
};
_group setBehaviourStrong (_settings select 0);
_group setCombatMode (_settings select 1);
_group setSpeedMode (_settings select 2);
_group setFormation (_settings select 3);
_group setVariable ["rav_commander_applied_posture", _appliedKey];
true
