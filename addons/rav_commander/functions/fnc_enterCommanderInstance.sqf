/* Enter exactly one isolated side context. Nested context switches are rejected. */
if (!isServer) exitWith {false};
params [["_instanceId", "", [""]]];
if (_instanceId isEqualTo "") exitWith {false};
private _active = missionNamespace getVariable ["rav_commander_active_instance", ""];
if (_active isNotEqualTo "") exitWith {false};
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_instanceId, createHashMap];
if (count _instance isEqualTo 0) exitWith {false};

private _liveNames = allVariables missionNamespace select {
    (_x select [0, 4]) isEqualTo "rav_" && {!([_x] call rav_fnc_isCommanderGlobalVariable)}
};
private _backup = createHashMap;
{
    _backup set [_x, missionNamespace getVariable _x];
} forEach _liveNames;
missionNamespace setVariable ["rav_commander_context_backup", _backup];
{ missionNamespace setVariable [_x, nil]; } forEach _liveNames;
private _state = _instance getOrDefault ["state", createHashMap];
{
    missionNamespace setVariable [_x, _state get _x];
} forEach (keys _state);
missionNamespace setVariable ["rav_commander_active_instance", _instanceId];
true
