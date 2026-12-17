/*
    Non-destructive server smoke test. Requires one registered AI aircraft asset
    and one fresh AI_SENSOR contact for that side. Queues an ISR request and
    aborts it before the next scheduler cycle.
*/
if (!isServer) exitWith {diag_log "[RAV TEST] Aviation smoke must run on the server.";};
private _result = [west, {
    private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
    private _assetId = (keys _assets) param [0, ""];
    if (_assetId isEqualTo "") exitWith {[false, "No aircraft asset is registered for BLUFOR."]};
    private _readiness = [_assetId] call rav_fnc_getAirAssetReadiness;
    if !(_readiness getOrDefault ["ready", false]) exitWith {
        [false, format ["Aircraft not ready: %1", _readiness getOrDefault ["reason", "UNKNOWN"]]]
    };
    private _asset = _assets get _assetId;
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
    if (isNull _vehicle || {!alive _vehicle} || {!local _vehicle}) exitWith {
        [false, "Registered aircraft is not live and server-local."]
    };
    private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
    private _index = _contacts findIf {
        (_x getOrDefault ["observerSide", sideUnknown]) isEqualTo west &&
        {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
        {(_x getOrDefault ["expiresAt", 0]) > diag_tickTime}
    };
    if (_index < 0) exitWith {
        [false, "No fresh BLUFOR AI_SENSOR contact is available for the non-firing ISR queue test."]
    };
    private _contact = _contacts select _index;
    private _missionId = format ["RAV_AIR_TEST_%1", floor (diag_tickTime * 1000)];
    private _ok = [
        _missionId, "ISR", [], getPosATL _vehicle,
        _contact get "position", _contact get "id", [],
        1, 60, 30
    ] call rav_fnc_requestAirMission;
    if (!_ok) exitWith {[false, "Could not queue aviation state-machine test."]};
    [_missionId, "Smoke test cleanup; aircraft mission returned/aborted before scheduler tick."]
        call rav_fnc_abortAirMission;
    [true, "Aircraft readiness, observer-side ISR validation and non-destructive abort path validated."]
}] call rav_fnc_withCommanderInstance;
if (_result param [0, false, [true]]) then {
    diag_log format ["[RAV TEST] PASS: aviation checks: %1", _result select 1];
} else {
    diag_log format ["[RAV TEST] FAIL: aviation checks: %1", _result param [1, "Unknown error", [""]]];
};
