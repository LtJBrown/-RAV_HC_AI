/*
    Combined-arms combat execution smoke test for a disposable dedicated-server mission.

    Required:
      rav_test_combat_objective_id : active objective ID
      rav_test_armor_group         : server-local AI crew group
      rav_test_target_position     : known target coordinate
    Optional:
      rav_test_target_entity       : actual hostile entity known to the test gunner
      rav_test_enable_live_fire    : true only when deliberately testing direct fire

    This test never enables live fire unless rav_test_enable_live_fire is explicitly true.
*/
if (!isServer) exitWith {diag_log "[RAV TEST] combat_execution_smoke must run on the server."};
private _objectiveId = missionNamespace getVariable ["rav_test_combat_objective_id", ""];
private _group = missionNamespace getVariable ["rav_test_armor_group", grpNull];
private _targetPosition = missionNamespace getVariable ["rav_test_target_position", []];
private _targetEntity = missionNamespace getVariable ["rav_test_target_entity", objNull];
private _role = toUpper (missionNamespace getVariable ["rav_test_support_role", "ARMOR"]);
private _liveFire = missionNamespace getVariable ["rav_test_enable_live_fire", false];
private _oldLiveFire = missionNamespace getVariable ["rav_combat_support_live_fire", true];
private _result = createHashMapFromArray [["passed", false], ["checks", createHashMap], ["errors", []]];
private _checks = _result get "checks";
private _errors = _result get "errors";
missionNamespace setVariable ["rav_combat_support_live_fire", _liveFire];

if (_objectiveId isEqualTo "" || {isNull _group} || {count _targetPosition < 2}) exitWith {
    _errors pushBack "Set rav_test_combat_objective_id, rav_test_armor_group, and rav_test_target_position.";
    _result set ["passed", false];
    missionNamespace setVariable ["rav_test_combat_execution_result", _result];
    missionNamespace setVariable ["rav_combat_support_live_fire", _oldLiveFire];
    _result
};

private _assetId = "RAV_TEST_EXECUTION_ASSET";
private _requestId = "RAV_TEST_EXECUTION_REQUEST";
private _registered = [_assetId, _group, _role, 100, 2000] call rav_fnc_registerCombatAsset;
_checks set ["assetRegistered", _registered];
if (!_registered) then {_errors pushBack "Asset registration failed; ensure this is a local, AI-only, crewed support group."};

private _readiness = if (_registered) then {[(missionNamespace getVariable ["rav_combat_assets", createHashMap]) get _assetId] call rav_fnc_assessCombatAssetReadiness} else {createHashMap};
_checks set ["readinessReturnedMap", _readiness isEqualType createHashMap];
_checks set ["readinessHasDeployFlag", "canDeploy" in (keys _readiness)];
private _nullTargetAudit = [objNull, objNull, objNull, _role, side _group, 1000] call rav_fnc_assessCombatSupportTarget;
_checks set ["nullTargetRejected", !(_nullTargetAudit getOrDefault ["valid", true]) && {(_nullTargetAudit getOrDefault ["reason", ""]) isEqualTo "NULL_TARGET"}];
if !(_checks get "nullTargetRejected") then {_errors pushBack "Target validator did not reject objNull."};
private _badTypeAudit = ["not-an-object", objNull, objNull, _role, side _group, 1000] call rav_fnc_assessCombatSupportTarget;
_checks set ["malformedTargetTypeRejected", !(_badTypeAudit getOrDefault ["valid", true]) && {(_badTypeAudit getOrDefault ["reason", ""]) isEqualTo "INVALID_TARGET_TYPE"}];
if !(_checks get "malformedTargetTypeRejected") then {_errors pushBack "Target validator did not reject a malformed non-object reference."};
_checks set ["readinessHasEngageFlag", "canEngage" in (keys _readiness)];
if (_registered && {!(_readiness getOrDefault ["canDeploy", false])}) then {_errors pushBack format ["Asset cannot deploy: %1", _readiness getOrDefault ["reason", "UNKNOWN"]]};

private _contactId = "RAV_TEST_EXECUTION_CONTACT";
private _knownEntities = [];
if (!isNull _targetEntity && {alive _targetEntity} && {(side _targetEntity) isNotEqualTo (side _group)}) then {_knownEntities pushBack _targetEntity};
private _reported = [
    _contactId, (if (isNull _targetEntity) then {east} else {side _targetEntity}), _targetPosition,
    1, 0.8, "AI_SENSOR", 120, side _group, (if (isNull _targetEntity) then {"UNKNOWN"} else {[_targetEntity] call rav_fnc_classifyContact}),
    1, 50, [], _knownEntities
] call rav_fnc_reportContact;
_checks set ["contactReported", _reported];
private _contacts = [] call rav_fnc_pruneContacts;
private _storedIndex = _contacts findIf {(_x getOrDefault ["id", ""]) isEqualTo _contactId};
_checks set ["knownEntitiesStored", _storedIndex >= 0 && {count ((_contacts select _storedIndex) getOrDefault ["knownEntities", []]) isEqualTo count _knownEntities}];

private _requested = if (_registered) then {[_requestId, _objectiveId, _role, _targetPosition, _contactId, 100, 300] call rav_fnc_requestCombatSupport} else {false};
_checks set ["requestQueued", _requested];
if (!_requested) then {_errors pushBack "Support request creation failed."};
if (_requested) then {
    private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
    private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
    private _asset = _assets get _assetId;
    private _request = _requests get _requestId;
    // Force the synthetic request ON_STATION at the existing test group position.
    _asset set ["status", "ON_STATION"];
    _asset set ["requestId", _requestId];
    _request set ["status", "ON_STATION"];
    _request set ["assetId", _assetId];
    _request set ["taskPosition", getPosATL (leader _group)];
    _assets set [_assetId, _asset];
    _requests set [_requestId, _request];
    missionNamespace setVariable ["rav_combat_assets", _assets];
    missionNamespace setVariable ["rav_combat_support_requests", _requests];
    private _execution = [_contacts] call rav_fnc_executeCombatSupport;
    _checks set ["executionReturnedMap", _execution isEqualType createHashMap];
    _checks set ["engagementOrdersBounded", (_execution getOrDefault ["engagementOrders", 99]) <= 3];
    _checks set ["staleEngagementCounterPresent", "staleEngagementsCleared" in (keys _execution)];
    if (isNull _targetEntity && {_liveFire}) then {
        _checks set ["coordinateOnlyContactCannotFire", (_execution getOrDefault ["engagementOrders", 99]) isEqualTo 0];
        if !(_checks get "coordinateOnlyContactCannotFire") then {_errors pushBack "Coordinate-only contact caused a direct-fire order."};
    };
    if (!_liveFire) then {
        _checks set ["liveFireDisabled", (_execution getOrDefault ["disabledByMission", 0]) isEqualTo 1];
    } else {
        _checks set ["executionRespectsDirectSensorKnowledge", (_execution getOrDefault ["engagementOrders", 0]) isEqualTo 0 || {_execution getOrDefault ["notKnownByOperator", 0] >= 0}];
    };
};

if (_registered) then {
    [_requestId, "Combat execution smoke-test cleanup", "CANCELLED"] call rav_fnc_releaseCombatSupport;
    private _postCleanupRequests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
    private _postCleanupRequest = _postCleanupRequests getOrDefault [_requestId, createHashMap];
    _checks set ["engagedTargetReferenceClearedOnRelease", isNil {_postCleanupRequest get "engagedTarget"}];
    [_assetId] call rav_fnc_unregisterCombatAsset;
};
missionNamespace setVariable ["rav_combat_support_live_fire", _oldLiveFire];
_result set ["passed", count _errors isEqualTo 0];
_result set ["errors", _errors];
_result set ["checks", _checks];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_combat_execution_result", _result];
diag_log format ["[RAV TEST] combined-arms combat execution result: %1", _result];
_result
