/*
    Selects a terrain-aware support position behind/around a hostile last-known
    track, relative to the friendly objective. It scores a direct approach and
    bounded lateral alternatives when route-risk budget is available.

    [_assetId, _objectivePosition, _targetPosition, _role, _side, _group, _contacts]
        call rav_fnc_getCombatSupportPosition
    Returns a HashMap with selected position and route-risk diagnostics.
*/
if (!isServer) exitWith {createHashMapFromArray [["position", []], ["reason", "SERVER_ONLY"]]};
params [
    ["_assetId", "", [""]],
    ["_objectivePosition", [], [[]]],
    ["_targetPosition", [], [[]]],
    ["_role", "GENERAL", [""]],
    ["_side", sideUnknown, [west]],
    ["_group", grpNull, [grpNull]],
    ["_contacts", [], [[]]]
];
if (count _objectivePosition < 2) exitWith {createHashMapFromArray [["position", []], ["reason", "INVALID_OBJECTIVE_POSITION"]]};
private _objective = +_objectivePosition;
if (count _objective < 3) then {_objective pushBack 0};
private _target = if (count _targetPosition >= 2) then {+_targetPosition} else {+_objective};
if (count _target < 3) then {_target pushBack 0};
private _dx = (_target select 0) - (_objective select 0);
private _dy = (_target select 1) - (_objective select 1);
private _length = sqrt ((_dx * _dx) + (_dy * _dy));
if (_length < 1) then {_dx = 1; _dy = 0; _length = 1};
private _standoff = switch (toUpper _role) do {
    case "ANTI_AIR": {260};
    case "ANTI_ARMOR": {480};
    case "ARMOR": {360};
    case "MECHANIZED": {220};
    default {400};
};
private _seed = 0;
{_seed = _seed + _x} forEach toArray _assetId;
private _sideSign = if ((_seed mod 2) isEqualTo 0) then {1} else {-1};
private _lateral = 35 + ((_seed mod 4) * 25);
private _preferred = [
    (_target select 0) - ((_dx / _length) * _standoff) - ((_dy / _length) * _lateral * _sideSign),
    (_target select 1) - ((_dy / _length) * _standoff) + ((_dx / _length) * _lateral * _sideSign),
    _target select 2
];
private _selectorRole = if (_role isEqualTo "MECHANIZED") then {"RESERVE"} else {"SUPPORT"};
private _selection = [_preferred, "REINFORCE", _selectorRole, _target, 90] call rav_fnc_selectTacticalPosition;
private _bestPosition = _selection getOrDefault ["position", []];
if (count _bestPosition < 2) then {
    private _fallback = [_objective, "HOLD", "GARRISON", [], 80] call rav_fnc_selectTacticalPosition;
    _bestPosition = _fallback getOrDefault ["position", +_objective];
    _selection = _fallback;
};

private _routeScore = 0;
private _routeSamples = 0;
private _routeEvaluated = false;
private _start = if (!isNull _group && {local _group} && {count units _group > 0}) then {getPosATL (leader _group)} else {_objective};
private _budget = missionNamespace getVariable ["rav_combat_support_route_budget", 0];
if (_budget > 0 && {count _bestPosition >= 2}) then {
    missionNamespace setVariable ["rav_combat_support_route_budget", _budget - 1];
    private _directRoute = [_start, _bestPosition, _side, _selectorRole, _contacts] call rav_fnc_evaluateApproachRoute;
    _routeScore = _directRoute getOrDefault ["score", 0];
    _routeSamples = _directRoute getOrDefault ["sampleCount", 0];
    _routeEvaluated = true;

    if (_routeScore >= 35) then {
        private _alternativeSide = -_sideSign;
        private _alternativePreferred = [
            (_preferred select 0) - ((_dy / _length) * 140 * _alternativeSide),
            (_preferred select 1) + ((_dx / _length) * 140 * _alternativeSide),
            _preferred select 2
        ];
        private _alternative = [_alternativePreferred, "REINFORCE", _selectorRole, _target, 85] call rav_fnc_selectTacticalPosition;
        private _alternativePosition = _alternative getOrDefault ["position", []];
        if (count _alternativePosition >= 2) then {
            private _secondBudget = missionNamespace getVariable ["rav_combat_support_route_budget", 0];
            if (_secondBudget > 0) then {
                missionNamespace setVariable ["rav_combat_support_route_budget", _secondBudget - 1];
                private _alternativeRoute = [_start, _alternativePosition, _side, _selectorRole, _contacts] call rav_fnc_evaluateApproachRoute;
                private _alternativeScore = (_alternativeRoute getOrDefault ["score", 1e6]) + ((_alternativePosition distance2D _preferred) * 0.01);
                if (_alternativeScore < _routeScore) then {
                    _bestPosition = +_alternativePosition;
                    _selection = _alternative;
                    _routeScore = _alternativeScore;
                    _routeSamples = _alternativeRoute getOrDefault ["sampleCount", 0];
                };
            };
        };
    };
};

createHashMapFromArray [
    ["position", _bestPosition], ["reason", if (_routeEvaluated) then {"TERRAIN_AND_ROUTE_SCORED"} else {"TERRAIN_POSITION_FALLBACK"}],
    ["role", toUpper _role], ["routeScore", _routeScore], ["routeSamples", _routeSamples],
    ["coverCount", _selection getOrDefault ["coverCount", 0]],
    ["slopePercent", _selection getOrDefault ["slopePercent", 1000]],
    ["computedAt", diag_tickTime]
]
