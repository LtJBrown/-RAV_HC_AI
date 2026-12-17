/*
    Runs one bounded commander decision cycle.
*/
if (!isServer) exitWith { false };
if !(missionNamespace getVariable ["rav_core_initialized", false]) exitWith { false };

private _snapshot = [] call rav_fnc_collectSnapshot;
private _newSensorContacts = [_snapshot] call rav_fnc_scanContacts;
private _assessment = [_snapshot] call rav_fnc_assessForces;
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _contacts = [] call rav_fnc_pruneContacts;
private _objectiveAssessments = [_snapshot, _objectives, _contacts] call rav_fnc_assessObjectives;
private _decisions = [_objectives, _objectiveAssessments] call rav_fnc_makeTacticalDecisions;

missionNamespace setVariable ["rav_objective_assessments", _objectiveAssessments];
missionNamespace setVariable ["rav_tactical_decisions", _decisions];
missionNamespace setVariable ["rav_positioning_cycle_stats", createHashMapFromArray [
    ["queries", 0], ["cacheHits", 0], ["candidatesEvaluated", 0],
    ["waterRejected", 0], ["slopeRejected", 0], ["noSafeCandidate", 0],
    ["approachQueries", 0], ["approachCacheHits", 0], ["approachSamples", 0],
    ["approachVisibleSamples", 0], ["approachWaterSamples", 0],
    ["overwatchQueries", 0], ["overwatchCacheHits", 0],
    ["overwatchCandidatesEvaluated", 0], ["overwatchCandidatesVisible", 0], ["overwatchNoLOS", 0],
    ["routeRecoveryQueries", 0], ["routeRecoveryCandidates", 0], ["routeRecoveryRejected", 0],
    ["routeRecoveryAccepted", 0], ["routeRecoveryFailed", 0], ["routeRecoveryBudgetSkipped", 0]
]];
missionNamespace setVariable ["rav_route_recovery_budget", 3];
missionNamespace setVariable ["rav_combat_support_route_budget", 3];

private _assignmentState = [_objectives] call rav_fnc_processAssignments;
private _plan = [_snapshot, _objectives] call rav_fnc_buildPlan;
private _ordersIssued = [_plan] call rav_fnc_executePlan;
private _coordination = [_objectives, _decisions] call rav_fnc_coordinateObjectiveOperations;
_decisions = missionNamespace getVariable ["rav_tactical_decisions", _decisions];
private _operationPicture = [_objectives, _objectiveAssessments, _decisions] call rav_fnc_updateObjectiveOperations;
private _automaticReinforcementRequests = [_objectives, _objectiveAssessments] call rav_fnc_generateReinforcementNeeds;
private _reinforcementsDispatched = [_snapshot, _objectives, _decisions] call rav_fnc_processReinforcements;
private _combinedArmsRequestsCreated = [_objectives, _decisions, _contacts] call rav_fnc_generateCombinedArmsRequests;
private _combatSupportState = [_contacts] call rav_fnc_processCombatSupport;
// Vehicle recovery advances before routine servicing; recovered vehicles then
// enter the service/crew-replacement flow before they can return to the pool.
private _combatAssetRecoveryState = call rav_fnc_processCombatAssetRecovery;
// Asset management runs after recovery and support allocation but before
// direct-fire execution. Withdrawing assets cannot receive new fire orders.
private _combatAssetManagementState = call rav_fnc_manageCombatAssets;
private _combatExecutionState = [_contacts] call rav_fnc_executeCombatSupport;
private _transportChanges = call rav_fnc_processTransport;
private _supplyRequestsFulfilled = call rav_fnc_processSupplyRequests;
private _supplyDeliveryChanges = call rav_fnc_processSupplyDeliveries;

private _state = missionNamespace getVariable ["rav_core_state", createHashMap];
_state set ["lastCommanderCycleAt", diag_tickTime];
_state set ["lastForceAssessment", _assessment];
_state set ["lastObjectiveAssessments", _objectiveAssessments];
_state set ["lastTacticalDecisions", _decisions];
_state set ["plannedAssignments", count _plan];
_state set ["ordersIssued", _ordersIssued];
_state set ["objectiveCoordination", _coordination];
_state set ["objectiveOperations", _operationPicture];
_state set ["operationRoleChanges", _coordination getOrDefault ["roleChanges", 0]];
_state set ["operationWaypointRetasks", _coordination getOrDefault ["waypointsRetasked", 0]];
_state set ["operationRetaskFailures", _coordination getOrDefault ["retaskFailures", 0]];
_state set ["attackMovementPhaseChanges", _coordination getOrDefault ["attackPhaseChanges", 0]];
_state set ["attackObjectivesWaitingForSupport", _coordination getOrDefault ["supportWaitingObjectives", 0]];
_state set ["attackObjectivesWithAssaultReleased", _coordination getOrDefault ["assaultReleasedObjectives", 0]];
_state set ["attackObjectivesWithReservesCommitted", _coordination getOrDefault ["reserveCommittedObjectives", 0]];
_state set ["attackSupportTimeouts", _coordination getOrDefault ["supportTimeouts", 0]];
_state set ["objectiveOperationPhaseChanges", _operationPicture getOrDefault ["phaseChanges", 0]];
_state set ["terrainPositioning", missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap]];
_state set ["assignmentState", _assignmentState];
_state set ["activeObjectiveAssignments", _assignmentState getOrDefault ["active", 0]];
_state set ["arrivedObjectiveAssignments", _assignmentState getOrDefault ["arrived", 0]];
_state set ["assignmentsWaitingForLocality", _assignmentState getOrDefault ["waitingLocality", 0]];
_state set ["assignmentsReleasePending", _assignmentState getOrDefault ["releasePending", 0]];
_state set ["assignmentsCancelPending", _assignmentState getOrDefault ["cancelPending", 0]];
_state set ["assignmentWaypointsRecovered", _assignmentState getOrDefault ["waypointRecovered", 0]];
_state set ["assignmentRetries", _assignmentState getOrDefault ["retried", 0]];
_state set ["assignmentFailures", _assignmentState getOrDefault ["failed", 0]];
_state set ["assignmentCancellations", _assignmentState getOrDefault ["cancelled", 0]];
_state set ["assignmentReleases", _assignmentState getOrDefault ["released", 0]];
_state set ["movementMovingAssignments", _assignmentState getOrDefault ["movementMoving", 0]];
_state set ["movementWaitingAssignments", _assignmentState getOrDefault ["movementWaiting", 0]];
_state set ["movementCombatPausedAssignments", _assignmentState getOrDefault ["movementCombatPaused", 0]];
_state set ["movementStalledAssignments", _assignmentState getOrDefault ["movementStalled", 0]];
_state set ["movementProgressUpdates", _assignmentState getOrDefault ["movementProgressUpdates", 0]];
_state set ["routeRecoverySuccesses", _assignmentState getOrDefault ["routeRecoverySuccess", 0]];
_state set ["routeRecoveryFailures", _assignmentState getOrDefault ["routeRecoveryFailed", 0]];
_state set ["activeIntelContacts", count _contacts];
_state set ["sensorContactsUpdated", _newSensorContacts];
_state set ["reinforcementRequestsCreated", _automaticReinforcementRequests];
_state set ["reinforcementGroupsDispatched", _reinforcementsDispatched];
_state set ["combinedArmsRequestsCreated", _combinedArmsRequestsCreated];
_state set ["combatSupportState", _combatSupportState];
_state set ["combatAssetRecoveryState", _combatAssetRecoveryState];
_state set ["combatAssetManagementState", _combatAssetManagementState];
_state set ["combatExecutionState", _combatExecutionState];
_state set ["combatTargetClaims", _combatExecutionState getOrDefault ["activeTargetClaims", 0]];
_state set ["combatTargetHandoffs", _combatExecutionState getOrDefault ["targetHandoffs", 0]];
_state set ["combatDuplicateTargetsAvoided", _combatExecutionState getOrDefault ["duplicateTargetsAvoided", 0]];
_state set ["combatSupportAssets", count (missionNamespace getVariable ["rav_combat_assets", createHashMap])];
_state set ["combatSupportRequests", count (missionNamespace getVariable ["rav_combat_support_requests", createHashMap])];
_state set ["transportStateChanges", _transportChanges];
_state set ["supplyRequestsFulfilled", _supplyRequestsFulfilled];
_state set ["supplyDeliveryStateChanges", _supplyDeliveryChanges];
missionNamespace setVariable ["rav_core_state", _state];

private _activeTaskCount = _assignmentState getOrDefault ["active", 0];
private _arrivedTaskCount = _assignmentState getOrDefault ["arrived", 0];
private _waitingTaskCount = _assignmentState getOrDefault ["waitingLocality", 0];
private _recoveredWaypointCount = _assignmentState getOrDefault ["waypointRecovered", 0];
private _retryCount = _assignmentState getOrDefault ["retried", 0];
private _failureCount = _assignmentState getOrDefault ["failed", 0];
private _positioningStats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
if (
    _ordersIssued > 0 || {_recoveredWaypointCount > 0} || {_retryCount > 0} || {_failureCount > 0} ||
    {(_coordination getOrDefault ["roleChanges", 0]) > 0} || {(_coordination getOrDefault ["waypointsRetasked", 0]) > 0} ||
    {(_operationPicture getOrDefault ["phaseChanges", 0]) > 0} ||
    {(_assignmentState getOrDefault ["routeRecoverySuccess", 0]) > 0} || {(_assignmentState getOrDefault ["movementStalled", 0]) > 0} ||
    {(_coordination getOrDefault ["attackPhaseChanges", 0]) > 0} || {(_coordination getOrDefault ["supportTimeouts", 0]) > 0} ||
    {(_combatSupportState getOrDefault ["allocated", 0]) > 0} || {(_combatSupportState getOrDefault ["waypointsIssued", 0]) > 0} ||
    {_combinedArmsRequestsCreated > 0} || {(_combatExecutionState getOrDefault ["engagementOrders", 0]) > 0} ||
    {(_combatExecutionState getOrDefault ["ammoReserveHolds", 0]) > 0} ||
    {(_combatExecutionState getOrDefault ["targetHandoffs", 0]) > 0} ||
    {(_combatExecutionState getOrDefault ["duplicateTargetsAvoided", 0]) > 0} ||
    {(_combatExecutionState getOrDefault ["weaponEnvelopeRejected", 0]) > 0} ||
    {(_combatAssetManagementState getOrDefault ["serviceReturnsStarted", 0]) > 0} ||
    {(_combatAssetManagementState getOrDefault ["serviceActions", 0]) > 0} ||
    {(_combatAssetManagementState getOrDefault ["serviceCompleted", 0]) > 0} ||
    {(_combatAssetManagementState getOrDefault ["assetsLost", 0]) > 0} ||
    {(_combatAssetManagementState getOrDefault ["assetsNeedingReinforcement", 0]) > 0} ||
    {(_combatAssetRecoveryState getOrDefault ["recoveryAssetsDispatched", 0]) > 0} ||
    {(_combatAssetRecoveryState getOrDefault ["vehiclesTowed", 0]) > 0} ||
    {(_combatAssetRecoveryState getOrDefault ["recoveryCompleted", 0]) > 0} ||
    {(_combatAssetRecoveryState getOrDefault ["recoveryFailed", 0]) > 0}
) then {
    ["Commander cycle: %1 plans, %2 orders, %3 active, %4 arrived, %5 locality-waiting, %6 roles updated, %7 operation retasks, %8 objective phases changed, %9 failures, %10 terrain queries (%11 cache hits / %12 candidates), %13 approach queries (%14 visible samples), %15 overwatch LOS candidates of %16 evaluated, %17 route recoveries, %18 movement stalls, %19 attack phase changes, %20 waiting on support, %21 reserve commits.", [
        count _plan, _ordersIssued, _activeTaskCount, _arrivedTaskCount, _waitingTaskCount,
        _coordination getOrDefault ["roleChanges", 0], _coordination getOrDefault ["waypointsRetasked", 0],
        _operationPicture getOrDefault ["phaseChanges", 0], _failureCount,
        _positioningStats getOrDefault ["queries", 0], _positioningStats getOrDefault ["cacheHits", 0], _positioningStats getOrDefault ["candidatesEvaluated", 0],
        _positioningStats getOrDefault ["approachQueries", 0], _positioningStats getOrDefault ["approachVisibleSamples", 0],
        _positioningStats getOrDefault ["overwatchCandidatesVisible", 0], _positioningStats getOrDefault ["overwatchCandidatesEvaluated", 0],
        _assignmentState getOrDefault ["routeRecoverySuccess", 0], _assignmentState getOrDefault ["movementStalled", 0],
        _coordination getOrDefault ["attackPhaseChanges", 0], _coordination getOrDefault ["supportWaitingObjectives", 0],
        _coordination getOrDefault ["reserveCommittedObjectives", 0]
    ]] call rav_fnc_log;
    ["Combined-arms support: %1 new requests, %2 allocated, %3 deploying, %4 on station, %5 locality waiting, %6 failed, %7 route samples.", [
        _combinedArmsRequestsCreated, _combatSupportState getOrDefault ["allocated", 0],
        _combatSupportState getOrDefault ["deploying", 0], _combatSupportState getOrDefault ["onStation", 0],
        _combatSupportState getOrDefault ["waitingLocality", 0], _combatSupportState getOrDefault ["failed", 0],
        _combatSupportState getOrDefault ["routeEvaluations", 0]
    ]] call rav_fnc_log;
    if (
        (_combatAssetRecoveryState getOrDefault ["recoveryAssetsDispatched", 0]) > 0 ||
        {(_combatAssetRecoveryState getOrDefault ["vehiclesTowed", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["recoveryCompleted", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["recoveryFailed", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["externalRecoveryRequired", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["trackedWinchOperations", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["trackedWinchCompleted", 0]) > 0} ||
        {(_combatAssetRecoveryState getOrDefault ["profiledVehicleTargets", 0]) > 0}
    ) then {
        ["Vehicle recovery: %1 platforms dispatched, %2 tow operations, %3 vehicles delivered, %4 failures, %5 external recovery, %6 tracked winches active, %7 tracked recoveries completed, %8 profiled vehicle targets, %9 custom handlers.", [
            _combatAssetRecoveryState getOrDefault ["recoveryAssetsDispatched", 0],
            _combatAssetRecoveryState getOrDefault ["vehiclesTowed", 0],
            _combatAssetRecoveryState getOrDefault ["recoveryCompleted", 0],
            _combatAssetRecoveryState getOrDefault ["recoveryFailed", 0],
            _combatAssetRecoveryState getOrDefault ["externalRecoveryRequired", 0],
            _combatAssetRecoveryState getOrDefault ["trackedWinchOperations", 0],
            _combatAssetRecoveryState getOrDefault ["trackedWinchCompleted", 0],
            _combatAssetRecoveryState getOrDefault ["profiledVehicleTargets", 0],
            _combatAssetRecoveryState getOrDefault ["customRecoveryHandlersUsed", 0]
        ]] call rav_fnc_log;
    };
    if (
        (_combatAssetManagementState getOrDefault ["serviceReturnsStarted", 0]) > 0 ||
        {(_combatAssetManagementState getOrDefault ["serviceActions", 0]) > 0} ||
        {(_combatAssetManagementState getOrDefault ["serviceCompleted", 0]) > 0} ||
        {(_combatAssetManagementState getOrDefault ["assetsLost", 0]) > 0} ||
        {(_combatAssetManagementState getOrDefault ["assetsNeedingReinforcement", 0]) > 0}
    ) then {
        ["Combat asset management: %1 returns started, %2 service actions, %3 returns completed, %4 requests requeued, %5 awaiting supply, %6 locality waits, %7 lost, %8 need reinforcement.", [
            _combatAssetManagementState getOrDefault ["serviceReturnsStarted", 0],
            _combatAssetManagementState getOrDefault ["serviceActions", 0],
            _combatAssetManagementState getOrDefault ["serviceCompleted", 0],
            _combatAssetManagementState getOrDefault ["requestsRequeued", 0],
            _combatAssetManagementState getOrDefault ["waitingForSupplyPoint", 0],
            _combatAssetManagementState getOrDefault ["serviceLocalityWaits", 0],
            _combatAssetManagementState getOrDefault ["assetsLost", 0],
            _combatAssetManagementState getOrDefault ["assetsNeedingReinforcement", 0]
        ]] call rav_fnc_log;
        ["Crew recovery: %1 replacement crew assigned, %2 assets waiting for crew.", [
            _combatAssetManagementState getOrDefault ["crewReplacements", 0],
            _combatAssetManagementState getOrDefault ["awaitingCrew", 0]
        ]] call rav_fnc_log;
    };
    if ((_combatExecutionState getOrDefault ["requestsChecked", 0]) > 0) then {
        ["Combat execution: %1 checked, %2 orders, %3 ammo reserve holds, %4 emergency overrides, %5 target scores, %6 role rejects.", [
            _combatExecutionState getOrDefault ["requestsChecked", 0],
            _combatExecutionState getOrDefault ["engagementOrders", 0],
            _combatExecutionState getOrDefault ["ammoReserveHolds", 0],
            _combatExecutionState getOrDefault ["emergencyReserveOverrides", 0],
            _combatExecutionState getOrDefault ["targetScoresEvaluated", 0],
            _combatExecutionState getOrDefault ["rolePriorityRejected", 0]
        ]] call rav_fnc_log;
        ["Target coordination: %1 active claims, %2 handoffs, %3 duplicate assignments prevented, %4 weapon-envelope rejections.", [
            _combatExecutionState getOrDefault ["activeTargetClaims", 0],
            _combatExecutionState getOrDefault ["targetHandoffs", 0],
            _combatExecutionState getOrDefault ["duplicateTargetsAvoided", 0],
            _combatExecutionState getOrDefault ["weaponEnvelopeRejected", 0]
        ]] call rav_fnc_log;
    };
};

true
