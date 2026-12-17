/*
    Module_F entry point for native RAV Eden modules.
    Modules are queued until the editor bootstrap pass has collected all placed
    logic objects. Trigger/late activations are applied immediately afterward.
*/
params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];
if (!isServer || {!_activated} || {isNull _logic}) exitWith {false};

if (missionNamespace getVariable ["rav_editor_bootstrap_complete", false]) exitWith {
    [_logic] call rav_fnc_applyEditorModule
};

private _pending = missionNamespace getVariable ["rav_editor_pending_modules", []];
_pending pushBackUnique _logic;
missionNamespace setVariable ["rav_editor_pending_modules", _pending];
true
