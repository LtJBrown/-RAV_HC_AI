/*
    Abort a queued mission immediately. An issued burst cannot be recalled, so
    an active mission is marked for abort after its current firing window ends.
    [_id, _reason] call rav_fnc_abortFireMission
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]], ["_reason", "Aborted by mission control", [""]]];
private _missions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
private _mission = _missions getOrDefault [_id, createHashMap];
if (count _mission isEqualTo 0 || {(_mission getOrDefault ["status", ""]) in ["COMPLETE", "ABORTED", "FAILED"]}) exitWith {false};

if ((_mission getOrDefault ["status", ""]) isEqualTo "FIRING") exitWith {
    _mission set ["abortRequested", true];
    _mission set ["failureReason", _reason];
    _mission set ["updatedAt", diag_tickTime];
    _missions set [_id, _mission];
    missionNamespace setVariable ["rav_fire_missions", _missions];
    true
};

_mission set ["status", "ABORTED"];
_mission set ["failureReason", _reason];
_mission set ["updatedAt", diag_tickTime];
_missions set [_id, _mission];
missionNamespace setVariable ["rav_fire_missions", _missions];
true
