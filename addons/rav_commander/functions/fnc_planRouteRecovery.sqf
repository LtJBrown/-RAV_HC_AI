/*
    Plans one intermediate terrain-aware recovery waypoint for a stalled group.

    Candidate points are offset laterally from the straight-line corridor. Each
    candidate is terrain-adjusted and evaluated as two sampled route legs. The
    selected point is an intermediate waypoint only; the original task target
    is restored when the group reaches it.

    This is a route-risk heuristic, not engine pathfinding. It uses side-scoped
    last-known contacts and never reads live hostile positions.

    [_startATL, _finalATL, _side, _role, _contacts]
        call rav_fnc_planRouteRecovery
*/
if (!isServer) exitWith {createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]};
params [
    ["_startPosition", [], [[]]],
    ["_finalPosition", [], [[]]],
    ["_friendlySide", sideUnknown, [west]],
    ["_role", "GARRISON", [""]],
    ["_contacts", [], [[]]]
];

if (count _startPosition < 2 || {count _finalPosition < 2}) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "INVALID_ROUTE_ENDPOINTS"]]
};
private _start = +_startPosition;
private _finish = +_finalPosition;
private _distance = _start distance2D _finish;
if (_distance < 260) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "ROUTE_TOO_SHORT"], ["distance", _distance]]
};
if (_friendlySide isEqualTo sideUnknown) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "UNKNOWN_FRIENDLY_SIDE"]]
};

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
private _budget = missionNamespace getVariable ["rav_route_recovery_budget", 3];
if (_budget <= 0) exitWith {
    _stats set ["routeRecoveryBudgetSkipped", (_stats getOrDefault ["routeRecoveryBudgetSkipped", 0]) + 1];
    missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];
    createHashMapFromArray [["valid", false], ["reason", "CYCLE_BUDGET_EXHAUSTED"], ["candidatesEvaluated", 0]]
};
missionNamespace setVariable ["rav_route_recovery_budget", _budget - 1];

private _direct = [_start, _finish, _friendlySide, _role, _contacts] call rav_fnc_evaluateApproachRoute;
if !(_direct getOrDefault ["valid", false]) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "DIRECT_ROUTE_ASSESSMENT_FAILED"]]
};
private _directRisk = _direct getOrDefault ["score", 0];
private _dx = (_finish select 0) - (_start select 0);
private _dy = (_finish select 1) - (_start select 1);
private _length = sqrt ((_dx * _dx) + (_dy * _dy));
if (_length < 1) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "ZERO_LENGTH_ROUTE"]]
};
private _lateral = [-(_dy / _length), _dx / _length];
private _candidates = [];
{
    private _fraction = _x select 0;
    private _offset = _x select 1;
    private _sign = _x select 2;
    _candidates pushBack [
        (_start select 0) + (_dx * _fraction) + ((_lateral select 0) * _offset * _sign),
        (_start select 1) + (_dy * _fraction) + ((_lateral select 1) * _offset * _sign),
        0
    ];
} forEach [
    [0.35, 95, 1], [0.35, 95, -1],
    [0.50, 145, 1], [0.50, 145, -1],
    [0.65, 95, 1], [0.65, 95, -1]
];

private _bestPosition = [];
private _bestCost = 1e12;
private _bestRisk = 1e12;
private _bestTerrain = createHashMap;
private _evaluated = 0;
private _rejected = 0;
{
    private _preferred = _x;
    private _selection = [_preferred, "ATTACK", _role, [], 40] call rav_fnc_selectTacticalPosition;
    private _candidate = _selection getOrDefault ["position", []];
    if (count _candidate >= 2 && {(_candidate distance2D _start) >= 70} && {(_candidate distance2D _finish) >= 110}) then {
        private _firstLeg = [_start, _candidate, _friendlySide, _role, _contacts] call rav_fnc_evaluateApproachRoute;
        private _secondLeg = [_candidate, _finish, _friendlySide, _role, _contacts] call rav_fnc_evaluateApproachRoute;
        if ((_firstLeg getOrDefault ["valid", false]) && {(_secondLeg getOrDefault ["valid", false])}) then {
            _evaluated = _evaluated + 1;
            private _legRisk = (_firstLeg getOrDefault ["score", 0]) + (_secondLeg getOrDefault ["score", 0]);
            private _extraDistance = ((_start distance2D _candidate) + (_candidate distance2D _finish) - _distance) max 0;
            private _cover = _selection getOrDefault ["coverCount", 0];
            private _slope = _selection getOrDefault ["slopePercent", 45];
            private _cost = _legRisk + (_extraDistance * 0.012) + (_slope * 0.06) - (_cover * 0.25);
            if (_cost < _bestCost) then {
                _bestCost = _cost;
                _bestPosition = +_candidate;
                _bestRisk = _legRisk;
                _bestTerrain = _selection;
            };
        } else {
            _rejected = _rejected + 1;
        };
    } else {
        _rejected = _rejected + 1;
    };
} forEach _candidates;

_stats set ["routeRecoveryQueries", (_stats getOrDefault ["routeRecoveryQueries", 0]) + 1];
_stats set ["routeRecoveryCandidates", (_stats getOrDefault ["routeRecoveryCandidates", 0]) + _evaluated];
_stats set ["routeRecoveryRejected", (_stats getOrDefault ["routeRecoveryRejected", 0]) + _rejected];
private _valid = count _bestPosition >= 2 && {_bestCost <= (_directRisk + 16)};
if (_valid) then {
    _stats set ["routeRecoveryAccepted", (_stats getOrDefault ["routeRecoveryAccepted", 0]) + 1];
} else {
    _stats set ["routeRecoveryFailed", (_stats getOrDefault ["routeRecoveryFailed", 0]) + 1];
};
missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];

createHashMapFromArray [
    ["valid", _valid],
    ["position", if (_valid) then {_bestPosition} else {[]}],
    ["reason", if (_valid) then {"LATERAL_RECOVERY_WAYPOINT_SELECTED"} else {"NO_ACCEPTABLE_RECOVERY_CORRIDOR"}],
    ["directRisk", _directRisk], ["recoveryRisk", _bestRisk], ["recoveryCost", _bestCost],
    ["extraDistance", if (_valid) then {((_start distance2D _bestPosition) + (_bestPosition distance2D _finish) - _distance) max 0} else {0}],
    ["coverCount", _bestTerrain getOrDefault ["coverCount", 0]],
    ["slopePercent", _bestTerrain getOrDefault ["slopePercent", 1000]],
    ["candidatesEvaluated", _evaluated], ["candidatesRejected", _rejected],
    ["computedAt", diag_tickTime]
]
