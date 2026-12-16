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

private _plan = [_snapshot, _objectives] call rav_fnc_buildPlan;
private _ordersIssued = [_plan] call rav_fnc_executePlan;
private _automaticReinforcementRequests = [_objectives, _objectiveAssessments] call rav_fnc_generateReinforcementNeeds;
private _reinforcementsDispatched = [_snapshot, _objectives, _decisions] call rav_fnc_processReinforcements;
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
_state set ["activeIntelContacts", count _contacts];
_state set ["sensorContactsUpdated", _newSensorContacts];
_state set ["reinforcementRequestsCreated", _automaticReinforcementRequests];
_state set ["reinforcementGroupsDispatched", _reinforcementsDispatched];
_state set ["transportStateChanges", _transportChanges];
_state set ["supplyRequestsFulfilled", _supplyRequestsFulfilled];
_state set ["supplyDeliveryStateChanges", _supplyDeliveryChanges];
missionNamespace setVariable ["rav_core_state", _state];

if (_ordersIssued > 0) then {
    ["Commander cycle complete: %1 assignments evaluated, %2 movement orders issued, %3 intel contacts active.", [count _plan, _ordersIssued, count _contacts]] call rav_fnc_log;
};

true
