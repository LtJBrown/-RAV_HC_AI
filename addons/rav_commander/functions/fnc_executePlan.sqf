/*
    Executes movement assignments only for groups currently local to server.
    Player-containing groups are never autonomously redirected.

    RAV tracks its own waypoint index and replaces only that waypoint.
    Existing mission waypoints are otherwise left untouched.
*/
if (!isServer) exitWith { 0 };
params [["_plan", [], [[]]]];

private _ordersIssued = 0;

{
    private _assignment = _x;
    private _group = _assignment get "group";
    private _objectiveId = _assignment get "objectiveId";
    private _targetPos = _assignment get "position";

    if (
        !isNull _group &&
        { local _group } &&
        { { alive _x } count units _group > 0 } &&
        { { isPlayer _x } count units _group isEqualTo 0 }
    ) then {
        private _previousObjective = _group getVariable ["rav_commander_objective", ""];
        private _previousIndex = _group getVariable ["rav_commander_waypoint", -1];
        private _needsWaypoint = !(_previousObjective isEqualTo _objectiveId);

        if (!_needsWaypoint && {_previousIndex >= 0}) then {
            private _waypoints = waypoints _group;
            if (_previousIndex < count _waypoints) then {
                private _oldPosition = waypointPosition [_group, _previousIndex];
                _needsWaypoint = (_oldPosition distance2D _targetPos) > 150;
            } else {
                _needsWaypoint = true;
            };
        };

        if (_needsWaypoint) then {
            if (_previousIndex >= 0 && {_previousIndex < count (waypoints _group)}) then {
                deleteWaypoint [_group, _previousIndex];
            };

            private _waypoint = _group addWaypoint [_targetPos, 0];
            _waypoint setWaypointType "MOVE";
            _waypoint setWaypointCompletionRadius 75;
            _waypoint setWaypointBehaviour "AWARE";
            _waypoint setWaypointCombatMode "YELLOW";
            _waypoint setWaypointSpeed "NORMAL";

            _group setVariable ["rav_commander_objective", _objectiveId];
            _group setVariable ["rav_commander_waypoint", _waypoint select 1];
            _group setCurrentWaypoint _waypoint;
            _ordersIssued = _ordersIssued + 1;
        };
    };
} forEach _plan;

_ordersIssued
