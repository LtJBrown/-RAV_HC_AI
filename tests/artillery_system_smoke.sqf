/*
    Non-destructive server smoke test. Requires one registered battery.
    Queues a manual-approval fire request and aborts it without firing.
*/
if (!isServer) exitWith {diag_log "[RAV TEST] Artillery smoke must run on the server.";};
private _failures = [];
private _side = west;
private _result = [_side, {
    private _batteries = missionNamespace getVariable ["rav_artillery_batteries", createHashMap];
    private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
    private _instance = (missionNamespace getVariable ["rav_commander_instances", createHashMap]) getOrDefault [_activeId, createHashMap];
    private _side = _instance getOrDefault ["side", sideUnknown];
    private _ids = keys _batteries;
    private _batteryId = _ids param [0, ""];
    if (_batteryId isEqualTo "") exitWith {[false, "No artillery battery is registered for this side."]};
    private _battery = _batteries get _batteryId;
    private _gun = _battery getOrDefault ["gun", objNull];
    if (isNull _gun || {!alive _gun} || {!local _gun}) exitWith {[false, "Artillery battery is not live and server-local."]};
    private _ammo = [_gun] call rav_fnc_getArtilleryAmmoState;
    if (count _ammo isEqualTo 0) exitWith {[false, "No physical artillery magazines were detected."]};
    private _missionId = format ["RAV_TEST_%1", floor (diag_tickTime * 1000)];
    private _ok = [
        _missionId, getPosATL _gun, "", 1, 1, 60, "", 500, true
    ] call rav_fnc_requestFireMission;
    if (!_ok) exitWith {[false, "Could not queue non-firing approval test."]};
    private _mission = (missionNamespace getVariable ["rav_fire_missions", createHashMap]) get _missionId;
    private _held = (_mission getOrDefault ["status", ""]) isEqualTo "WAIT_APPROVAL";
    [_missionId, "Smoke test cleanup; no round was fired."] call rav_fnc_abortFireMission;
    [_held, if (_held) then {"Battery and approval queue validated."} else {"Approval state was not retained."}]
}] call rav_fnc_withCommanderInstance;
if !(_result param [0, false, [true]]) then {_failures pushBack (_result param [1, "Artillery test failed.", [""]]);};
if (count _failures isEqualTo 0) then {
    diag_log format ["[RAV TEST] PASS: artillery source checks: %1", _result select 1];
} else {
    diag_log format ["[RAV TEST] FAIL: %1", _failures];
};
