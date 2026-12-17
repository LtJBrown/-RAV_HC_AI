/*
    Run a mission script function in one side's isolated RAV state.

    [west, { ["OBJ_BRAVO", west, getMarkerPos "obj_b" ] call rav_fnc_registerObjective; }]
        call rav_fnc_withCommanderInstance;

    Optional third argument is passed to the code block as its call argument.
*/
if (!isServer) exitWith {false};
params ["_side", ["_code", {}, [{}]], ["_arguments", [], [[]]]];
private _instanceId = if (_side isEqualType "") then {
    switch (toLower _side) do {
        case "west": {str west};
        case "east": {str east};
        case "resistance": {str resistance};
        case "guerrilla": {str resistance};
        case "guer": {str resistance};
        default {""};
    }
} else {str _side};
private _validInstanceIds = [str west, str east, str resistance];
if !(_instanceId in _validInstanceIds) exitWith {false};
if ((missionNamespace getVariable ["rav_commander_active_instance", ""]) isEqualTo _instanceId) exitWith {_arguments call _code};
if !([_instanceId] call rav_fnc_enterCommanderInstance) exitWith {false};
private _result = _arguments call _code;
[_instanceId] call rav_fnc_exitCommanderInstance;
_result
