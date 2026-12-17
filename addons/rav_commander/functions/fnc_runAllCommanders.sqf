/* Force one independent decision cycle for each enabled side instance. */
if (!isServer) exitWith {false};
if !(missionNamespace getVariable ["rav_commander_instances_initialized", false]) exitWith {false};
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _ran = 0;
{
    private _id = _x;
    private _instance = _instances getOrDefault [_id, createHashMap];
    if (count _instance > 0 && {_instance getOrDefault ["enabled", false]}) then {
        _instance set ["nextCycleAt", 0];
        _instances set [_id, _instance];
        missionNamespace setVariable ["rav_commander_instances", _instances];
        if ([_id] call rav_fnc_runCommanderInstance) then {_ran = _ran + 1;};
        _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    };
} forEach (keys _instances);
_ran > 0
