/*
    Returns a stable, mission-local key for a group managed by the commander.
    Group IDs and leader netIds are not reliable identity keys because they can
    be renamed or change when a group leader is replaced.
*/
if (!isServer) exitWith {""};
params [["_group", grpNull]];
if (isNull _group) exitWith {""};

private _key = _group getVariable ["rav_commander_group_key", ""];
if (_key isEqualTo "") then {
    private _counter = (missionNamespace getVariable ["rav_commander_group_key_counter", 0]) + 1;
    missionNamespace setVariable ["rav_commander_group_key_counter", _counter];
    _key = format ["RAV_GROUP_%1", _counter];
    _group setVariable ["rav_commander_group_key", _key];
};
_key
