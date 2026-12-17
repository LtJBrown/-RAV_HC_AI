/*
    Abort a queued air request immediately. An assigned aircraft is routed
    back to its registered home position; passengers are not teleported.
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]], ["_reason", "Aborted by mission control", [""]]];
private _missions = missionNamespace getVariable ["rav_air_missions", createHashMap];
private _mission = _missions getOrDefault [_id, createHashMap];
if (count _mission isEqualTo 0 || {(_mission getOrDefault ["status", ""]) in ["COMPLETE", "ABORTED", "FAILED"]}) exitWith {false};

private _assetId = _mission getOrDefault ["assetId", ""];
private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
private _asset = _assets getOrDefault [_assetId, createHashMap];
private _vehicle = _asset getOrDefault ["vehicle", objNull];

if (count _asset > 0 && {!isNull _vehicle} && {alive _vehicle}) then {
    private _home = _asset getOrDefault ["homePosition", getPosATL _vehicle];
    _mission set ["status", "RETURNING"];
    _mission set ["abortRequested", true];
    _mission set ["returnPosition", +_home];
    _mission set ["failureReason", _reason];
    _mission set ["updatedAt", diag_tickTime];
    _asset set ["status", "RETURNING"];
    _assets set [_assetId, _asset];
    if (local _vehicle) then {
        _vehicle doMove _home;
    };
} else {
    _mission set ["status", "ABORTED"];
    _mission set ["failureReason", _reason];
    _mission set ["updatedAt", diag_tickTime];
    if (count _asset > 0) then {
        _asset set ["status", "LOST"];
        _asset set ["missionId", ""];
        _assets set [_assetId, _asset];
    };
};
_missions set [_id, _mission];
missionNamespace setVariable ["rav_air_missions", _missions];
missionNamespace setVariable ["rav_air_assets", _assets];
true
