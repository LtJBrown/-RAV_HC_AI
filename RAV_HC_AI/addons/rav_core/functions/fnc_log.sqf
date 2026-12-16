/*
    Usage:
      ["message"] call rav_fnc_log;
      ["format %1", [_value]] call rav_fnc_log;
*/
params [
    ["_message", "", [""]],
    ["_arguments", [], [[]]]
];

if (_message isEqualTo "") exitWith { false };

private _line = if (_arguments isEqualTo []) then {
    _message
} else {
    format ([_message] + _arguments)
};

diag_log format ["[RAV_HC_AI][%1] %2", diag_tickTime toFixed 2, _line];

if (missionNamespace getVariable ["rav_core_debug", false]) then {
    systemChat format ["[RAV] %1", _line];
};

true
