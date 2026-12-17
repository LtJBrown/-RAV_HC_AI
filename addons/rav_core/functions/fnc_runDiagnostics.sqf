/*
    Run an on-demand server-side integrity audit of RAV mission state.
    Usage: [] call rav_fnc_runDiagnostics;
    Returns a HashMap containing ok, counts, warnings, and checkedAt.
    This function observes state only; it does not repair or mutate mission records.
*/
if (!isServer) exitWith {createHashMapFromArray [["ok", false], ["error", "SERVER_ONLY"]]};

private _warnings = [];
private _counts = createHashMap;

private _objectives = missionNamespace getVariable ["rav_objectives", []];
_counts set ["objectives", count _objectives];
{
    if (isNil {_x get "id"} || {(_x getOrDefault ["id", ""]) isEqualTo ""}) then {
        _warnings pushBack "Objective record is missing an ID.";
    };
    if (isNil {_x get "position"} || {count (_x getOrDefault ["position", []]) < 2}) then {
        _warnings pushBack format ["Objective %1 has no valid position.", _x getOrDefault ["id", "UNKNOWN"]];
    };
} forEach _objectives;

private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _reserveAvailable = 0;
private _reserveDeployed = 0;
{
    private _record = _reserves get _x;
    private _group = _record getOrDefault ["group", grpNull];
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    if (_status isEqualTo "AVAILABLE") then {_reserveAvailable = _reserveAvailable + 1};
    if (_status isEqualTo "DEPLOYED") then {_reserveDeployed = _reserveDeployed + 1};
    if (isNull _group) then {
        _warnings pushBack format ["Reserve %1 references a null group.", _x];
    } else {
        if (_status isEqualTo "AVAILABLE" && {!local _group}) then {
            _warnings pushBack format ["Available reserve %1 is not server-local.", _x];
        };
    };
} forEach (keys _reserves);
_counts set ["reserves", count _reserves];
_counts set ["reservesAvailable", _reserveAvailable];
_counts set ["reservesDeployed", _reserveDeployed];

private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _assetsAvailable = 0;
private _assetsAssigned = 0;
{
    private _record = _assets get _x;
    private _vehicle = _record getOrDefault ["vehicle", objNull];
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    if (_status isEqualTo "AVAILABLE") then {_assetsAvailable = _assetsAvailable + 1};
    if (_status in ["ASSIGNED", "SUPPLY_DELIVERY"]) then {_assetsAssigned = _assetsAssigned + 1};
    if (isNull _vehicle) then {
        _warnings pushBack format ["Transport asset %1 references a null vehicle.", _x];
    } else {
        if (_status isEqualTo "AVAILABLE" && {!alive _vehicle}) then {
            _warnings pushBack format ["Available transport asset %1 references a destroyed vehicle.", _x];
        };
        if (_status isEqualTo "AVAILABLE" && {!local _vehicle}) then {
            _warnings pushBack format ["Available transport asset %1 is not server-local.", _x];
        };
    };
} forEach (keys _assets);
_counts set ["transportAssets", count _assets];
_counts set ["transportAvailable", _assetsAvailable];
_counts set ["transportAssigned", _assetsAssigned];

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
{
    private _pointId = _x;
    private _point = _points get _pointId;
    private _stock = _point getOrDefault ["stock", createHashMap];
    {
        private _amount = _stock getOrDefault [_x, -1];
        if !(_amount isEqualType 0 && {_amount >= 0}) then {
            _warnings pushBack format ["Supply point %1 has invalid %2 stock.", _pointId, _x];
        };
    } forEach ["AMMO", "FUEL", "REPAIR", "MEDICAL"];
} forEach (keys _points);
_counts set ["supplyPoints", count _points];

private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _deliveriesActive = 0;
private _deliveriesFailed = 0;
private _deliveriesReserved = 0;
{
    private _delivery = _deliveries get _x;
    private _status = _delivery getOrDefault ["status", "UNKNOWN"];
    if (_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
        _deliveriesActive = _deliveriesActive + 1;
    };
    if (_status isEqualTo "FAILED") then {_deliveriesFailed = _deliveriesFailed + 1};
    if (_delivery getOrDefault ["stockReserved", false]) then {_deliveriesReserved = _deliveriesReserved + 1};
    if (_status isEqualTo "FAILED" && {_delivery getOrDefault ["stockReserved", false]}) then {
        _warnings pushBack format ["Failed delivery %1 still has reserved stock; reconcile it explicitly.", _x];
    };
} forEach (keys _deliveries);
_counts set ["supplyDeliveries", count _deliveries];
_counts set ["deliveriesActive", _deliveriesActive];
_counts set ["deliveriesFailed", _deliveriesFailed];
_counts set ["deliveriesWithReservedStock", _deliveriesReserved];

private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _assignmentActive = 0;
private _assignmentArrived = 0;
private _assignmentWaiting = 0;
private _assignmentReleasePending = 0;
private _assignmentCancelPending = 0;
private _assignmentFailed = 0;
private _objectiveIds = _objectives apply {_x getOrDefault ["id", ""]};
private _seenObjectiveIds = createHashMap;
{
    private _objectiveId = _x getOrDefault ["id", ""];
    if (_objectiveId isNotEqualTo "") then {
        if (_objectiveId in (keys _seenObjectiveIds)) then {
            _warnings pushBack format ["Duplicate objective ID %1 is registered more than once.", _objectiveId];
        } else {
            _seenObjectiveIds set [_objectiveId, true];
        };
    };
} forEach _objectives;
{
    private _assignmentKey = _x;
    private _assignment = _assignments get _assignmentKey;
    private _assignmentStatus = _assignment getOrDefault ["status", "UNKNOWN"];
    private _group = _assignment getOrDefault ["group", grpNull];
    private _objectiveId = _assignment getOrDefault ["objectiveId", ""];

    switch (_assignmentStatus) do {
        case "ACTIVE": {_assignmentActive = _assignmentActive + 1};
        case "ARRIVED": {_assignmentArrived = _assignmentArrived + 1};
        case "WAIT_LOCALITY": {_assignmentWaiting = _assignmentWaiting + 1};
        case "RELEASE_PENDING": {_assignmentReleasePending = _assignmentReleasePending + 1};
        case "CANCEL_PENDING": {_assignmentCancelPending = _assignmentCancelPending + 1};
        case "FAILED": {_assignmentFailed = _assignmentFailed + 1};
        case "CANCELLED": {};
        case "RELEASED": {};
        default {_warnings pushBack format ["Objective assignment %1 has unknown status %2.", _assignmentKey, _assignmentStatus]};
    };

    if (_assignmentStatus in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING"] && {isNull _group}) then {
        _warnings pushBack format ["Objective assignment %1 is %2 but references a null group.", _assignmentKey, _assignmentStatus];
    };

    if (!isNull _group) then {
        private _storedGroupKey = _group getVariable ["rav_commander_group_key", ""];
        if (_assignmentStatus in ["ACTIVE", "ARRIVED"] && {(_assignment getOrDefault ["waypointOperationRole", ""]) isNotEqualTo ""} && {(_assignment getOrDefault ["operationRole", ""]) isNotEqualTo (_assignment getOrDefault ["waypointOperationRole", ""])}) then {
            _warnings pushBack format ["Objective assignment %1 waypoint role %2 does not match current operation role %3.", _assignmentKey, _assignment getOrDefault ["waypointOperationRole", ""], _assignment getOrDefault ["operationRole", ""]];
        };
        if (_storedGroupKey isNotEqualTo _assignmentKey) then {
            _warnings pushBack format ["Objective assignment %1 group identity key does not match the assignment map key.", _assignmentKey];
        };
        if (_assignmentStatus in ["ACTIVE", "ARRIVED"] && {(_group getVariable ["rav_commander_objective", ""]) isNotEqualTo _objectiveId}) then {
            _warnings pushBack format ["Objective assignment %1 does not match the group's RAV objective variable.", _assignmentKey];
        };
        if (_assignmentStatus in ["ACTIVE", "ARRIVED"] && {{isPlayer _x} count units _group > 0}) then {
            _warnings pushBack format ["Objective assignment %1 is %2 but its group contains a player.", _assignmentKey, _assignmentStatus];
        };
        if (_assignmentStatus isEqualTo "ACTIVE" && {!local _group}) then {
            _warnings pushBack format ["Objective assignment %1 is ACTIVE but its group is not server-local; it should be WAIT_LOCALITY.", _assignmentKey];
        };
        if (_assignmentStatus isEqualTo "ACTIVE" && {local _group}) then {
            private _targetPosition = _assignment getOrDefault ["targetPosition", []];
            private _ownedWaypoints = (waypoints _group) select {
                private _waypointIndex = _x select 1;
                (waypointName [_group, _waypointIndex]) isEqualTo "RAV_HC_AI_OBJECTIVE"
            };
            private _assignmentLeader = leader _group;
            private _leaderInCombat = !isNull _assignmentLeader && {(behaviour _assignmentLeader) isEqualTo "COMBAT"};
            if (count _ownedWaypoints isEqualTo 0 && {!_leaderInCombat}) then {
                _warnings pushBack format ["Objective assignment %1 is ACTIVE but has no tagged RAV objective waypoint outside combat.", _assignmentKey];
            };
            if (count _ownedWaypoints > 1) then {
                _warnings pushBack format ["Objective assignment %1 has %2 tagged RAV objective waypoints; expected one.", _assignmentKey, count _ownedWaypoints];
            };
            if (count _ownedWaypoints isEqualTo 1 && {(waypointType [_group, (_ownedWaypoints select 0) select 1]) isNotEqualTo "MOVE"}) then {
                _warnings pushBack format ["Objective assignment %1 has a tagged RAV waypoint with an unexpected type.", _assignmentKey];
            };
            if (count _targetPosition < 2) then {
                _warnings pushBack format ["Objective assignment %1 is ACTIVE but has an invalid target position.", _assignmentKey];
            };
            if (_assignment getOrDefault ["routeRecoveryActive", false]) then {
                private _recoveryWaypoint = _assignment getOrDefault ["routeRecoveryWaypoint", []];
                private _recoveryFinalTarget = _assignment getOrDefault ["routeRecoveryFinalTarget", []];
                if (count _recoveryWaypoint < 2 || {count _recoveryFinalTarget < 2}) then {
                    _warnings pushBack format ["Objective assignment %1 has an incomplete route-recovery record.", _assignmentKey];
                };
                if (count _ownedWaypoints isNotEqualTo 1) then {
                    _warnings pushBack format ["Objective assignment %1 is recovering a route without exactly one RAV waypoint.", _assignmentKey];
                };
                if (count _targetPosition >= 2 && {count _recoveryWaypoint >= 2} && {(_targetPosition distance2D _recoveryWaypoint) > 10}) then {
                    _warnings pushBack format ["Objective assignment %1 target does not match its active route-recovery waypoint.", _assignmentKey];
                };
            };
            private _movementState = _assignment getOrDefault ["movementState", ""];
            if (_movementState isNotEqualTo "" && {!(_movementState in ["TASK_UPDATED", "MOVING", "WAITING", "COMBAT_PAUSE", "RESUMED_AFTER_COMBAT", "STALLED", "ROUTE_RECOVERY", "WAYPOINT_RETRY"])}) then {
                _warnings pushBack format ["Objective assignment %1 has unknown movement state %2.", _assignmentKey, _movementState];
            };
        };
    };

    if (_assignmentStatus in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"] && {!(_objectiveId in _objectiveIds)}) then {
        _warnings pushBack format ["Objective assignment %1 references missing objective %2.", _assignmentKey, _objectiveId];
    };
    private _operationRole = _assignment getOrDefault ["operationRole", ""];
    if (_operationRole isNotEqualTo "" && {!(_operationRole in ["ASSAULT", "SUPPORT", "RESERVE", "SECURITY", "DEFENDER", "ANCHOR", "GARRISON"])}) then {
        _warnings pushBack format ["Objective assignment %1 has unknown coordinated role %2.", _assignmentKey, _operationRole];
    };
};
_counts set ["objectiveAssignments", count _assignments];
_counts set ["objectiveAssignmentsActive", _assignmentActive];
_counts set ["objectiveAssignmentsArrived", _assignmentArrived];
_counts set ["objectiveAssignmentsWaitingLocality", _assignmentWaiting];
_counts set ["objectiveAssignmentsReleasePending", _assignmentReleasePending];
_counts set ["objectiveAssignmentsCancelPending", _assignmentCancelPending];
_counts set ["objectiveAssignmentsFailed", _assignmentFailed];
private _routeRecoveryActiveCount = 0;
private _combatPausedAssignments = 0;
private _stalledAssignments = 0;
{
    private _assignment = _assignments get _x;
    private _status = _assignment getOrDefault ["status", "UNKNOWN"];
    private _isOperational = _status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"];
    if (_isOperational && {_assignment getOrDefault ["routeRecoveryActive", false]}) then {
        _routeRecoveryActiveCount = _routeRecoveryActiveCount + 1;
    };
    private _movementState = _assignment getOrDefault ["movementState", ""];
    if (_isOperational && {_movementState isEqualTo "COMBAT_PAUSE"}) then {
        _combatPausedAssignments = _combatPausedAssignments + 1;
    };
    if (_isOperational && {_movementState isEqualTo "STALLED"}) then {
        _stalledAssignments = _stalledAssignments + 1;
    };
} forEach (keys _assignments);
_counts set ["routeRecoveryActiveAssignments", _routeRecoveryActiveCount];
_counts set ["combatPausedAssignments", _combatPausedAssignments];
_counts set ["stalledAssignments", _stalledAssignments];

private _operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
private _operationPhases = createHashMap;
private _knownOperationPhases = ["UNASSIGNED", "DEPLOYING", "CONSOLIDATING", "ON_STATION", "ATTACKING", "CONTESTED", "WAIT_LOCALITY"];
{
    private _operationId = _x;
    private _operation = _operations get _operationId;
    private _phase = _operation getOrDefault ["phase", "UNKNOWN"];
    _operationPhases set [_phase, (_operationPhases getOrDefault [_phase, 0]) + 1];
    if !(_phase in _knownOperationPhases) then {
        _warnings pushBack format ["Objective operation %1 has unknown phase %2.", _operationId, _phase];
    };
    if !(_operationId in _objectiveIds) then {
        _warnings pushBack format ["Objective operation %1 has no registered objective.", _operationId];
    };
    if ((_operation getOrDefault ["assignedGroups", -1]) < 0 || {(_operation getOrDefault ["activeGroups", -1]) < 0} || {(_operation getOrDefault ["arrivedGroups", -1]) < 0}) then {
        _warnings pushBack format ["Objective operation %1 contains a negative group count.", _operationId];
    };
} forEach (keys _operations);
_counts set ["objectiveOperations", count _operations];
_counts set ["objectiveOperationPhases", _operationPhases];

private _attackMovementStates = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _attackMovementPhases = createHashMap;
private _knownAttackMovementPhases = ["SUPPORT_DEPLOYMENT", "ASSAULT_ADVANCE", "RESERVE_COMMIT"];
{
    private _movementObjectiveId = _x;
    private _movementState = _attackMovementStates get _movementObjectiveId;
    private _movementPhase = _movementState getOrDefault ["phase", "UNKNOWN"];
    _attackMovementPhases set [_movementPhase, (_attackMovementPhases getOrDefault [_movementPhase, 0]) + 1];
    if !(_movementPhase in _knownAttackMovementPhases) then {
        _warnings pushBack format ["Attack movement state %1 has unknown phase %2.", _movementObjectiveId, _movementPhase];
    };
    if !(_movementObjectiveId in _objectiveIds) then {
        _warnings pushBack format ["Attack movement state %1 has no registered objective.", _movementObjectiveId];
    };
    if ((_movementState getOrDefault ["supportRequired", 0]) < 0 || {(_movementState getOrDefault ["supportReady", 0]) < 0} || {(_movementState getOrDefault ["supportReady", 0]) > (_movementState getOrDefault ["supportRequired", 0])}) then {
        _warnings pushBack format ["Attack movement state %1 has invalid support counts.", _movementObjectiveId];
    };
    if ((_movementState getOrDefault ["phaseStartedAt", -1]) < 0) then {
        _warnings pushBack format ["Attack movement state %1 has an invalid phase timestamp.", _movementObjectiveId];
    };
} forEach (keys _attackMovementStates);
_counts set ["attackMovementStates", count _attackMovementStates];
_counts set ["attackMovementPhases", _attackMovementPhases];

private _combatAssets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _combatRequests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _combatAssetAvailable = 0;
private _combatAssetAssigned = 0;
private _combatAssetOnStation = 0;
private _validCombatRoles = ["ARMOR", "ANTI_ARMOR", "ANTI_AIR", "MECHANIZED", "GENERAL"];
{
    private _assetId = _x;
    private _asset = _combatAssets get _assetId;
    private _group = _asset getOrDefault ["group", grpNull];
    private _role = _asset getOrDefault ["role", "UNKNOWN"];
    private _status = _asset getOrDefault ["status", "UNKNOWN"];
    if (_status isEqualTo "AVAILABLE") then {_combatAssetAvailable = _combatAssetAvailable + 1};
    if (_status in ["ASSIGNED", "WAIT_LOCALITY", "RELEASE_PENDING"]) then {_combatAssetAssigned = _combatAssetAssigned + 1};
    if (_status isEqualTo "ON_STATION") then {_combatAssetOnStation = _combatAssetOnStation + 1};
    if !(_role in _validCombatRoles) then {_warnings pushBack format ["Combat asset %1 has unknown role %2.", _assetId, _role]};
    if (isNull _group) then {
        _warnings pushBack format ["Combat asset %1 references a null group.", _assetId];
    } else {
        if (_status isEqualTo "AVAILABLE" && {!local _group}) then {
            _warnings pushBack format ["Available combat asset %1 is not server-local.", _assetId];
        };
        if ((_group getVariable ["rav_combat_asset_id", ""]) isNotEqualTo _assetId) then {
            _warnings pushBack format ["Combat asset %1 group registration variable does not match its registry key.", _assetId];
        };
        if (_status in ["ASSIGNED", "ON_STATION", "WAIT_LOCALITY"] && {(_asset getOrDefault ["requestId", ""]) isEqualTo ""}) then {
            _warnings pushBack format ["Combat asset %1 is %2 but has no request ID.", _assetId, _status];
        };
    };
} forEach (keys _combatAssets);
private _combatRequestActive = 0;
private _combatRequestFailed = 0;
private _validCombatRequestStatuses = ["QUEUED", "DEPLOYING", "ON_STATION", "WAIT_LOCALITY", "RELEASE_PENDING", "RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"];
{
    private _requestId = _x;
    private _request = _combatRequests get _requestId;
    private _status = _request getOrDefault ["status", "UNKNOWN"];
    private _assetId = _request getOrDefault ["assetId", ""];
    if (_status in ["QUEUED", "DEPLOYING", "ON_STATION", "WAIT_LOCALITY", "RELEASE_PENDING"]) then {_combatRequestActive = _combatRequestActive + 1};
    if (_status isEqualTo "FAILED") then {_combatRequestFailed = _combatRequestFailed + 1};
    if !(_status in _validCombatRequestStatuses) then {_warnings pushBack format ["Combat-support request %1 has unknown status %2.", _requestId, _status]};
    if (_status in ["DEPLOYING", "ON_STATION", "WAIT_LOCALITY", "RELEASE_PENDING"] && {_assetId isEqualTo ""}) then {
        _warnings pushBack format ["Combat-support request %1 is %2 but has no asset ID.", _requestId, _status];
    };
    if (_assetId isNotEqualTo "" && {count (_combatAssets getOrDefault [_assetId, createHashMap]) isEqualTo 0}) then {
        _warnings pushBack format ["Combat-support request %1 references missing asset %2.", _requestId, _assetId];
    };
    if ((_request getOrDefault ["priority", -1]) < 0 || {(_request getOrDefault ["priority", 101]) > 100}) then {
        _warnings pushBack format ["Combat-support request %1 has priority outside 0..100.", _requestId];
    };
    private _engagementStatus = _request getOrDefault ["engagementStatus", "NOT_STARTED"];
    private _validEngagementStatuses = ["NOT_STARTED", "DISABLED_BY_MISSION", "ASSET_MISSING", "WAITING_FOR_FRESH_CONTACT", "NO_AMMUNITION", "NO_LOCAL_WEAPON_OPERATOR", "LIMITED_MOBILITY_OR_DAMAGE", "NO_LOCAL_OPERATIONAL_CREWED_VEHICLE", "NULL_GROUP", "GROUP_NOT_LOCAL", "NO_LIVING_UNITS", "PLAYER_GROUP", "INFANTRY_OR_GENERAL_ASSET_NO_VEHICLE_WEAPON_PLATFORM", "WAITING_FOR_SENSOR_ENTITY", "NOT_KNOWN_BY_OPERATOR", "OUT_OF_RANGE", "NO_LINE_OF_SIGHT", "TARGET_SWITCH_COOLDOWN", "ENGAGING", "ASSET_NOT_ON_STATION", "ROLE_CATEGORY_MISMATCH", "NOT_HOSTILE", "TARGET_NOT_ALIVE", "VEHICLE_UNAVAILABLE", "OPERATOR_UNAVAILABLE", "OPERATOR_NOT_IN_VEHICLE", "INVALID_TARGET", "INVALID_TARGET_TYPE", "INVALID_OPERATOR_TYPE", "INVALID_VEHICLE_TYPE", "ORDER_BUDGET_WAIT"];
    if !(_engagementStatus in _validEngagementStatuses) then {
        _warnings pushBack format ["Combat-support request %1 has unknown engagement status %2.", _requestId, _engagementStatus];
    };
    if (_engagementStatus isEqualTo "ENGAGING") then {
        private _engagedTargetId = _request getOrDefault ["engagedTargetId", ""];
        private _engagedTarget = _request getOrDefault ["engagedTarget", objNull];
        private _engagedOperator = _request getOrDefault ["engagedOperator", objNull];
        private _engagedVehicle = _request getOrDefault ["engagedVehicle", objNull];
        if (_engagedTargetId isEqualTo "") then {
            _warnings pushBack format ["Combat-support request %1 is ENGAGING without an engaged target ID.", _requestId];
        };
        private _targetIsObject = _engagedTarget isEqualType objNull;
        private _operatorIsObject = _engagedOperator isEqualType objNull;
        private _vehicleIsObject = _engagedVehicle isEqualType objNull;
        if (!_targetIsObject) then {
            _warnings pushBack format ["Combat-support request %1 has a retained target reference with the wrong type.", _requestId];
        } else {
            if (isNull _engagedTarget || {!alive _engagedTarget}) then {
                _warnings pushBack format ["Combat-support request %1 is ENGAGING but its retained target is null or dead.", _requestId];
            } else {
                private _actualTargetId = netId _engagedTarget;
                if (_actualTargetId isEqualTo "") then {_actualTargetId = str _engagedTarget};
                if (_actualTargetId isNotEqualTo _engagedTargetId) then {
                    _warnings pushBack format ["Combat-support request %1 retained target reference does not match its target ID.", _requestId];
                };
                if ((_request getOrDefault ["side", sideUnknown]) isEqualTo (side _engagedTarget)) then {
                    _warnings pushBack format ["Combat-support request %1 is ENGAGING a target on its own side.", _requestId];
                };
            };
        };
        if (!_operatorIsObject) then {
            _warnings pushBack format ["Combat-support request %1 has a retained weapon-operator reference with the wrong type.", _requestId];
        } else {
            if (isNull _engagedOperator || {!alive _engagedOperator}) then {
                _warnings pushBack format ["Combat-support request %1 is ENGAGING without a living retained weapon operator.", _requestId];
            } else {
                if (!local _engagedOperator) then {
                    _warnings pushBack format ["Combat-support request %1 is ENGAGING but its retained weapon operator is not local.", _requestId];
                };
                if (_vehicleIsObject && {!isNull _engagedVehicle} && {(vehicle _engagedOperator) isNotEqualTo _engagedVehicle}) then {
                    _warnings pushBack format ["Combat-support request %1 retained weapon operator is no longer in its recorded vehicle.", _requestId];
                };
            };
        };
        if (!_vehicleIsObject) then {
            _warnings pushBack format ["Combat-support request %1 has a retained vehicle reference with the wrong type.", _requestId];
        } else {
            if (isNull _engagedVehicle || {!alive _engagedVehicle}) then {
                _warnings pushBack format ["Combat-support request %1 is ENGAGING without a living retained vehicle.", _requestId];
            } else {
                if (!local _engagedVehicle) then {
                    _warnings pushBack format ["Combat-support request %1 is ENGAGING but its retained vehicle is not local.", _requestId];
                };
            };
        };
    };
    if (_status in ["QUEUED", "DEPLOYING", "ON_STATION", "WAIT_LOCALITY"] && {!((_request getOrDefault ["role", ""]) in _validCombatRoles)}) then {
        _warnings pushBack format ["Combat-support request %1 has an invalid role.", _requestId];
    };
} forEach (keys _combatRequests);
_counts set ["combatSupportAssets", count _combatAssets];
_counts set ["combatSupportAssetsAvailable", _combatAssetAvailable];
_counts set ["combatSupportAssetsAssigned", _combatAssetAssigned];
_counts set ["combatSupportAssetsOnStation", _combatAssetOnStation];
_counts set ["combatSupportRequests", count _combatRequests];
_counts set ["combatSupportRequestsActive", _combatRequestActive];
_counts set ["combatSupportRequestsFailed", _combatRequestFailed];
private _engagementStatusCounts = createHashMap;
{
    private _request = _combatRequests get _x;
    private _engagementStatus = _request getOrDefault ["engagementStatus", "NOT_STARTED"];
    _engagementStatusCounts set [_engagementStatus, (_engagementStatusCounts getOrDefault [_engagementStatus, 0]) + 1];
} forEach (keys _combatRequests);
_counts set ["combatEngagementStatusCounts", _engagementStatusCounts];
private _liveFireEnabled = missionNamespace getVariable ["rav_combat_support_live_fire", true];
_counts set ["combatSupportLiveFireEnabled", _liveFireEnabled];

private _positioningStats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
private _positionCache = missionNamespace getVariable ["rav_tactical_position_cache", createHashMap];
private _approachCache = missionNamespace getVariable ["rav_approach_route_cache", createHashMap];
private _overwatchCache = missionNamespace getVariable ["rav_overwatch_position_cache", createHashMap];
_counts set ["terrainPositioningStats", _positioningStats];
_counts set ["terrainPositionCacheEntries", count _positionCache];
_counts set ["approachRouteCacheEntries", count _approachCache];
_counts set ["overwatchPositionCacheEntries", count _overwatchCache];
{
    private _metric = _positioningStats getOrDefault [_x, 0];
    if !(_metric isEqualType 0 && {_metric >= 0}) then {
        _warnings pushBack format ["Terrain-positioning metric %1 has an invalid value.", _x];
    };
} forEach [
    "queries", "cacheHits", "candidatesEvaluated", "waterRejected", "slopeRejected", "noSafeCandidate",
    "approachQueries", "approachCacheHits", "approachSamples", "approachVisibleSamples", "approachWaterSamples",
    "overwatchQueries", "overwatchCacheHits", "overwatchCandidatesEvaluated", "overwatchCandidatesVisible", "overwatchNoLOS",
    "routeRecoveryQueries", "routeRecoveryCandidates", "routeRecoveryRejected", "routeRecoveryAccepted", "routeRecoveryFailed", "routeRecoveryBudgetSkipped"
];
if (count _positionCache > 256) then {
    _warnings pushBack format ["Terrain-position cache contains %1 entries; expected 256 or fewer.", count _positionCache];
};
if (count _approachCache > 256) then {
    _warnings pushBack format ["Approach-route cache contains %1 entries; expected 256 or fewer.", count _approachCache];
};
if (count _overwatchCache > 128) then {
    _warnings pushBack format ["Overwatch-position cache contains %1 entries; expected 128 or fewer.", count _overwatchCache];
};

private _result = createHashMapFromArray [
    ["ok", count _warnings isEqualTo 0],
    ["checkedAt", diag_tickTime],
    ["counts", _counts],
    ["warnings", _warnings]
];

["Diagnostics complete: %1 warning(s), %2 objective(s), %3 assignment(s), %4 operation(s), %5 reserve(s), %6 transport asset(s), %7 supply point(s), %8 delivery record(s), %9 combat-support asset(s), %10 combat-support request(s).", [count _warnings, count _objectives, count _assignments, count _operations, count _reserves, count _assets, count _points, count _deliveries, count _combatAssets, count _combatRequests]] call rav_fnc_log;
{
    ["DIAGNOSTIC WARNING: %1", [_x]] call rav_fnc_log;
} forEach _warnings;

missionNamespace setVariable ["rav_last_diagnostics", _result];
_result
