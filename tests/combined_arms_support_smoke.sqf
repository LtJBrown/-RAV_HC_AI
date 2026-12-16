/*
    Combined-arms support smoke test. Run on the dedicated server in a disposable mission.
    Required mission variables:
      rav_test_combat_objective_id : active registered objective ID
      rav_test_armor_group         : existing server-local AI vehicle crew group
      rav_test_target_position     : known/last-known target position (ASL/ATL coordinates)
    Optional:
      rav_test_support_role        : defaults to ARMOR
*/
if (!isServer) exitWith {diag_log "[RAV TEST] combined_arms_support_smoke must run on the server."};
private _objectiveId = missionNamespace getVariable ["rav_test_combat_objective_id", ""];
private _group = missionNamespace getVariable ["rav_test_armor_group", grpNull];
private _target = missionNamespace getVariable ["rav_test_target_position", []];
private _role = toUpper (missionNamespace getVariable ["rav_test_support_role", "ARMOR"]);
private _result = createHashMapFromArray [
    ["startedAt", diag_tickTime], ["passed", false], ["checks", createHashMap], ["errors", []]
];
private _checks = _result get "checks";
private _errors = _result get "errors";
if (_objectiveId isEqualTo "" || {isNull _group} || {count _target < 2}) exitWith {
    _errors pushBack "Set rav_test_combat_objective_id, rav_test_armor_group, and rav_test_target_position first.";
    missionNamespace setVariable ["rav_test_combined_arms_result", _result];
    diag_log format ["[RAV TEST] combined arms support: %1", _result];
    _result
};
private _assetId = "RAV_TEST_COMBAT_ASSET";
private _requestId = "RAV_TEST_COMBAT_REQUEST";
private _registered = [_assetId, _group, _role, 100, 2000] call rav_fnc_registerCombatAsset;
_checks set ["assetRegistered", _registered];
if (!_registered) then {_errors pushBack "Support asset registration failed."};
private _requested = [_requestId, _objectiveId, _role, _target, "TEST_TRACK", 100, 900] call rav_fnc_requestCombatSupport;
_checks set ["requestQueued", _requested];
if (!_requested) then {_errors pushBack "Support request creation failed."};
private _state = call rav_fnc_processCombatSupport;
_checks set ["processorReturnedState", _state isEqualType createHashMap];
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _request = _requests getOrDefault [_requestId, createHashMap];
_checks set ["requestHasKnownStatus", (_request getOrDefault ["status", "UNKNOWN"]) in ["DEPLOYING", "ON_STATION", "WAIT_LOCALITY"]];
_checks set ["assetAllocated", (_request getOrDefault ["assetId", ""]) isEqualTo _assetId];
if !(_checks get "requestHasKnownStatus") then {_errors pushBack "Request did not allocate and enter a recognized deployment state; check asset range and vehicle role."};
if !(_checks get "assetAllocated") then {_errors pushBack "The registered support asset was not allocated to the smoke-test request."};
private _released = [_requestId, "Smoke test cleanup", "CANCELLED"] call rav_fnc_releaseCombatSupport;
_checks set ["releaseAccepted", _released];
if (!_released) then {_errors pushBack "Support request release failed."};
private _unregistered = [_assetId] call rav_fnc_unregisterCombatAsset;
_checks set ["assetUnregistered", _unregistered];
if (!_unregistered) then {_errors pushBack "Support asset unregister was deferred or failed; inspect locality and diagnostics."};
_result set ["passed", count _errors isEqualTo 0];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_combined_arms_result", _result];
diag_log format ["[RAV TEST] combined arms support result: %1", _result];
_result
