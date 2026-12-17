/*
    Clears RAV's direct-fire focus for a support asset.

    This function is intentionally server-side and locality guarded. It clears
    the AI operator's watch focus, asks the local vehicle to cease fire, and
    returns the support group to a cautious combat mode. Release handling then
    restores the asset's saved original group posture when appropriate.

    [_group, _operator, _vehicle] call rav_fnc_clearCombatSupportEngagement
*/
if (!isServer) exitWith {false};
params [
    ["_group", grpNull, [grpNull]],
    ["_operator", objNull, [objNull]],
    ["_vehicle", objNull, [objNull]]
];

if (!isNull _operator && {local _operator}) then {
    _operator doWatch objNull;
};
if (!isNull _vehicle && {local _vehicle}) then {
    _vehicle sendSimpleCommand "CEASE FIRE";
};
if (!isNull _group && {local _group}) then {
    _group setCombatMode "YELLOW";
};
true
