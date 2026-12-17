/* Execute one complete tactical decision cycle for exactly one side. */
if (!isServer) exitWith {false};
params [["_instanceId", "", [""]]];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_instanceId, createHashMap];
if (count _instance isEqualTo 0 || {!(_instance getOrDefault ["enabled", false])}) exitWith {false};
// Enforce the global Core stop at the entry point as well as in the scheduler.
// Direct mission-script calls must not bypass a disabled Core module.
if !(missionNamespace getVariable ["rav_core_enabled", true]) exitWith {
    _instance set ["status", "PAUSED_GLOBAL_CORE"];
    _instances set [_instanceId, _instance];
    missionNamespace setVariable ["rav_commander_instances", _instances];
    false
};
if (diag_tickTime < (_instance getOrDefault ["nextCycleAt", 0])) exitWith {false};
if !([_instanceId] call rav_fnc_enterCommanderInstance) exitWith {false};

private _side = _instance get "side";
private _settings = _instance getOrDefault ["settings", createHashMap];
missionNamespace setVariable ["rav_core_debug", _settings getOrDefault ["debug", false]];
private _coreState = missionNamespace getVariable ["rav_core_state", createHashMap];
if !(_coreState getOrDefault ["running", true]) exitWith {
    [_instanceId] call rav_fnc_exitCommanderInstance;
    _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    _instance = _instances getOrDefault [_instanceId, createHashMap];
    if (count _instance > 0) then {
        _instance set ["nextCycleAt", diag_tickTime + ((_settings getOrDefault ["cycleInterval", 15]) max 5)];
        _instance set ["status", "PAUSED"];
        _instances set [_instanceId, _instance];
        missionNamespace setVariable ["rav_commander_instances", _instances];
    };
    false
};
private _cycle = (_coreState getOrDefault ["cycle", 0]) + 1;
_coreState set ["cycle", _cycle];
_coreState set ["lastCycleAt", diag_tickTime];
_coreState set ["commanderSide", _side];
_coreState set ["commanderCallsign", _instance getOrDefault ["callsign", "RAV HQ"]];
missionNamespace setVariable ["rav_core_state", _coreState];

private _result = [_side] call rav_fnc_runCommander;
private _completedAt = diag_tickTime;
[_instanceId] call rav_fnc_exitCommanderInstance;

// Refresh only scheduler metadata; side subsystem state has already been saved.
_instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
_instance = _instances getOrDefault [_instanceId, createHashMap];
if (count _instance > 0) then {
    private _interval = (_settings getOrDefault ["cycleInterval", 15]) max 5;
    _instance set ["lastCycleAt", _completedAt];
    _instance set ["cycles", (_instance getOrDefault ["cycles", 0]) + 1];
    _instance set ["lastResult", _result];
    _instance set ["nextCycleAt", _completedAt + _interval];
    _instance set ["status", "RUNNING"];
    _instances set [_instanceId, _instance];
    missionNamespace setVariable ["rav_commander_instances", _instances];
};
_result
