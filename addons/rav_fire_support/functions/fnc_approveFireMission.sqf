/*
    Explicitly release a held fire mission.
    [_id] call rav_fnc_approveFireMission
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _missions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
private _mission = _missions getOrDefault [_id, createHashMap];
if (count _mission isEqualTo 0 || {(_mission getOrDefault ["status", ""]) isNotEqualTo "WAIT_APPROVAL"}) exitWith {false};
_mission set ["status", "QUEUED"];
_mission set ["approvedAt", diag_tickTime];
_missions set [_id, _mission];
missionNamespace setVariable ["rav_fire_missions", _missions];
true
