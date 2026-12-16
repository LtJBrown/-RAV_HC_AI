/*
    Coordinates all assigned groups working the same objective.

    Roles by posture:
      ATTACK: ASSAULT (strongest group), SUPPORT (second group), RESERVE (remaining)
      DEFEND: SECURITY (first group), DEFENDER (remaining groups)
      REINFORCE: ANCHOR (first group), RESERVE (remaining groups)
      HOLD: GARRISON

    Roles are deterministic: capability is ranked first, then stable group key.
    Role destinations are recalculated through rav_fnc_getObjectiveTaskPosition.
    Only server-local AI-only groups receive waypoint updates.

    Returns counters for objective/group coordination and waypoint retasking.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_objectives", [], [[]]],
    ["_decisions", missionNamespace getVariable ["rav_tactical_decisions", createHashMap], [createHashMap]]
];

private _now = diag_tickTime;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _groupsByObjective = createHashMap;
private _stats = createHashMapFromArray [
    ["objectives", 0],
    ["groups", 0],
    ["roleChanges", 0],
    ["waypointsRetasked", 0],
    ["retaskFailures", 0]
];

{
    private _key = _x;
    private _record = _assignments get _key;
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    private _objectiveId = _record getOrDefault ["objectiveId", ""];
    if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"] && {_objectiveId isNotEqualTo ""}) then {
        private _keys = _groupsByObjective getOrDefault [_objectiveId, []];
        _keys pushBack _key;
        _groupsByObjective set [_objectiveId, _keys];
    };
} forEach (keys _assignments);

{
    private _objective = _x;
    private _objectiveId = _objective getOrDefault ["id", ""];
    if (_objectiveId isNotEqualTo "" && {(_objective getOrDefault ["status", "active"]) isEqualTo "active"}) then {
        private _assignmentKeys = _groupsByObjective getOrDefault [_objectiveId, []];
        if (count _assignmentKeys > 0) then {
            _stats set ["objectives", (_stats get "objectives") + 1];
            private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
            private _posture = _decision getOrDefault ["posture", "HOLD"];
            private _ranked = [];

            {
                private _key = _x;
                private _record = _assignments get _key;
                private _group = _record getOrDefault ["group", grpNull];
                private _strength = 0;
                if (!isNull _group) then {
                    _strength = {alive _x} count units _group;
                    if ({alive _x && {vehicle _x isNotEqualTo _x}} count units _group > 0) then {
                        _strength = _strength + 3;
                    };
                };
                _ranked pushBack [-_strength, _key];
            } forEach _assignmentKeys;
            _ranked sort true;

            private _rank = 0;
            {
                private _key = _x select 1;
                private _record = _assignments get _key;
                private _group = _record getOrDefault ["group", grpNull];
                private _status = _record getOrDefault ["status", "UNKNOWN"];
                private _role = switch (_posture) do {
                    case "ATTACK": {
                        if (_rank isEqualTo 0) then {"ASSAULT"} else {
                            if (_rank isEqualTo 1) then {"SUPPORT"} else {"RESERVE"}
                        }
                    };
                    case "DEFEND": {if (_rank isEqualTo 0) then {"SECURITY"} else {"DEFENDER"}};
                    case "REINFORCE": {if (_rank isEqualTo 0) then {"ANCHOR"} else {"RESERVE"}};
                    default {"GARRISON"};
                };
                private _oldRole = _record getOrDefault ["operationRole", ""];
                private _roleChanged = _oldRole isNotEqualTo _role;
                if (_roleChanged) then {
                    _record set ["operationRole", _role];
                    _record set ["operationRoleChangedAt", _now];
                    _stats set ["roleChanges", (_stats get "roleChanges") + 1];
                };
                _record set ["operationRank", _rank];
                _record set ["operationPosture", _posture];
                _record set ["operationUpdatedAt", _now];

                if (!isNull _group && {local _group} && {_status in ["ACTIVE", "ARRIVED"]} && {{alive _x} count units _group > 0} && {{isPlayer _x} count units _group isEqualTo 0}) then {
                    private _oldTarget = _record getOrDefault ["targetPosition", []];
                    private _routeRecoveryActive = _record getOrDefault ["routeRecoveryActive", false];
                    private _newTarget = if (_routeRecoveryActive) then {
                        +(_record getOrDefault ["routeRecoveryWaypoint", _oldTarget])
                    } else {
                        if (_posture isEqualTo "HOLD" && {count _oldTarget >= 2}) then {
                            +_oldTarget
                        } else {
                            [
                                _objective,
                                _posture,
                                _record getOrDefault ["defenseSlot", _rank],
                                _decision,
                                _role,
                                _rank,
                                getPosATL (leader _group)
                            ] call rav_fnc_getObjectiveTaskPosition
                        }
                    };
                    private _targetMoved = count _newTarget >= 2 && {count _oldTarget >= 2} && {(_oldTarget distance2D _newTarget) > 75};
                    private _needsTarget = count _oldTarget < 2 && {count _newTarget >= 2};
                    private _lastRetask = _record getOrDefault ["lastOperationRetaskAt", 0];
                    private _debounce = if (_posture isEqualTo "ATTACK") then {120} else {30};
                    private _retaskAllowed = _roleChanged || {_now - _lastRetask >= _debounce};

                    if ((_targetMoved || _needsTarget) && {_retaskAllowed}) then {
                        private _completionRadius = _record getOrDefault ["completionRadius", _objective getOrDefault ["completionRadius", 100]];
                        private _effectiveCompletionRadius = if (_routeRecoveryActive) then {_completionRadius min 60} else {_completionRadius};
                        private _distance = (getPosATL (leader _group)) distance2D _newTarget;
                        if (_distance <= _effectiveCompletionRadius) then {
                            [_group, _record getOrDefault ["waypointIndex", -1], _oldTarget] call rav_fnc_clearObjectiveWaypoint;
                            _record set ["status", "ARRIVED"];
                            _record set ["targetPosition", +_newTarget];
                            _record set ["lastDistance", _distance];
                            _record set ["arrivedAt", _record getOrDefault ["arrivedAt", _now]];
                            _record set ["waypointIndex", -1];
                            _group setVariable ["rav_commander_waypoint", -1];
                        } else {
                            private _newIndex = [
                                _group,
                                _newTarget,
                                _record getOrDefault ["waypointIndex", -1],
                                _oldTarget,
                                _completionRadius,
                                _posture
                            ] call rav_fnc_issueObjectiveWaypoint;
                            if (_newIndex >= 0) then {
                                _record set ["targetPosition", +_newTarget];
                                _record set ["waypointIndex", _newIndex];
                                _record set ["lastDistance", _distance];
                                _record set ["lastPosition", getPosATL (leader _group)];
                                _record set ["lastProgressAt", _now];
                                _record set ["lastOperationRetaskAt", _now];
                                _record set ["status", "ACTIVE"];
                                _group setVariable ["rav_commander_waypoint", _newIndex];
                                _stats set ["waypointsRetasked", (_stats get "waypointsRetasked") + 1];
                            } else {
                                _stats set ["retaskFailures", (_stats get "retaskFailures") + 1];
                                _record set ["operationRetaskFailureAt", _now];
                            };
                        };
                    };
                };

                _assignments set [_key, _record];
                _stats set ["groups", (_stats get "groups") + 1];
                _rank = _rank + 1;
            } forEach _ranked;
        };
    };
} forEach _objectives;

missionNamespace setVariable ["rav_commander_assignments", _assignments];
_stats
