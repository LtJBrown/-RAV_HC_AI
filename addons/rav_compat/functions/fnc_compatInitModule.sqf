/*
    Module_F dispatcher for preserved NR6-HAL module class names.
    Before the post-init compatibility pass, modules are queued so dependent
    modules can be translated in deterministic order. Triggered/late modules
    are applied immediately after bootstrap completes.
*/
params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};

if (missionNamespace getVariable ["rav_compat_bootstrap_complete", false]) exitWith {
    [_logic] call rav_fnc_applyCompatModule
};

private _pending = missionNamespace getVariable ["rav_compat_pending_modules", []];
_pending pushBackUnique _logic;
missionNamespace setVariable ["rav_compat_pending_modules", _pending];
true
