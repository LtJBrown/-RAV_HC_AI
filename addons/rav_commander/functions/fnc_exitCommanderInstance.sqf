/* Persist active side state and restore the shared missionNamespace snapshot. */
if (!isServer) exitWith {false};
params [["_instanceId", "", [""]]];
if ((missionNamespace getVariable ["rav_commander_active_instance", ""]) isNotEqualTo _instanceId) exitWith {false};
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_instanceId, createHashMap];
private _backup = missionNamespace getVariable ["rav_commander_context_backup", createHashMap];
if (count _instance isEqualTo 0) exitWith {false};

private _state = createHashMap;
private _activeNames = allVariables missionNamespace select {
    (_x select [0, 4]) isEqualTo "rav_" && {!([_x] call rav_fnc_isCommanderGlobalVariable)}
};
{
    _state set [_x, missionNamespace getVariable _x];
} forEach _activeNames;
_instance set ["state", _state];
_instances set [_instanceId, _instance];
missionNamespace setVariable ["rav_commander_instances", _instances];

// Clear side-only state, including names that existed in the saved context but
// were deleted while this commander was active.
private _clearNames = +_activeNames;
{ _clearNames pushBackUnique _x; } forEach (keys _backup);
{
    if !([_x] call rav_fnc_isCommanderGlobalVariable) then {
        missionNamespace setVariable [_x, nil];
    };
} forEach _clearNames;
{
    missionNamespace setVariable [_x, _backup get _x];
} forEach (keys _backup);
missionNamespace setVariable ["rav_commander_context_backup", nil];
missionNamespace setVariable ["rav_commander_active_instance", ""];
true
