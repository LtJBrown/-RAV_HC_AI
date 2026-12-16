/*
    Runs one bounded commander decision cycle.
    Called by the core server scheduler.
*/
if (!isServer) exitWith { false };
if !(missionNamespace getVariable ["rav_core_initialized", false]) exitWith { false };

private _snapshot = [] call rav_fnc_collectSnapshot;
private _assessment = [_snapshot] call rav_fnc_assessForces;
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _plan = [_snapshot, _objectives] call rav_fnc_buildPlan;
private _ordersIssued = [_plan] call rav_fnc_executePlan;

private _state = missionNamespace getVariable ["rav_core_state", createHashMap];
_state set ["lastCommanderCycleAt", diag_tickTime];
_state set ["lastForceAssessment", _assessment];
_state set ["plannedAssignments", count _plan];
_state set ["ordersIssued", _ordersIssued];
missionNamespace setVariable ["rav_core_state", _state];

if (_ordersIssued > 0) then {
    ["Commander cycle complete: %1 assignments evaluated, %2 movement orders issued.", [count _plan, _ordersIssued]] call rav_fnc_log;
};

true
