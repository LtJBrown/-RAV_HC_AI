/*
    Switch the legacy missionNamespace-backed RAV subsystem state into one
    isolated side commander context. Containers are copied recursively; Arma
    object/group handles remain references to the same world entities.
*/
if (!isServer) exitWith {false};
params [["_instanceId", "", [""]]];
if (_instanceId isEqualTo "") exitWith {false};
private _active = missionNamespace getVariable ["rav_commander_active_instance", ""];
if (_active isNotEqualTo "") exitWith {_active isEqualTo _instanceId};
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

// Remove the currently loaded side's state before installing the requested side.
{ missionNamespace setVariable [_x, nil]; } forEach _liveNames;
private _state = _instance getOrDefault ["state", createHashMap];
{
    missionNamespace setVariable [_x, _state get _x];
} forEach (keys _state);
missionNamespace setVariable ["rav_commander_active_instance", _instanceId];
true
