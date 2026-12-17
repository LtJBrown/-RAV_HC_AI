/*
    Configure counter-battery policy for the currently active side commander.
    Call inside rav_fnc_withCommanderInstance.
    [true, true] call rav_fnc_setCounterBatterySettings;
*/
if (!isServer) exitWith {false};
params [
    ["_enabled", false, [true]],
    ["_requiresApproval", true, [true]]
];
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
if (isNil {_instances get _activeId}) exitWith {false};
missionNamespace setVariable ["rav_counter_battery_enabled", _enabled];
missionNamespace setVariable ["rav_counter_battery_requires_approval", _requiresApproval];
true
