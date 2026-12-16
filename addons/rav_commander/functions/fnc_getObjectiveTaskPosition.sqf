/*
    Resolves a terrain-aware tactical destination for one group/objective assignment.

    1.5.0 selects locally suitable terrain. 1.6.0 also scores the sampled
    approach corridor from the group's current position and uses a dedicated
    approximate-LOS overwatch selector for ATTACK/SUPPORT elements.

    The approach evaluator uses only side-scoped last-known intelligence. It
    is not engine pathfinding and does not inspect live hostile positions.

    [_objective, _posture, _slotIndex, _decision, _operationRole, _roleRank,
     _groupCurrentPosition] call rav_fnc_getObjectiveTaskPosition
*/
if (!isServer) exitWith {[]};
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_posture", "HOLD", [""]],
    ["_slotIndex", 0, [0]],
    ["_decision", createHashMap, [createHashMap]],
    ["_operationRole", "", [""]],
    ["_roleRank", 0, [0]],
    ["_startPosition", [], [[]]]
];

private _centre = _objective getOrDefault ["position", []];
if (count _centre < 2) exitWith {[]};
private _centre3D = +_centre;
if (count _centre3D < 3) then {_centre3D pushBack 0};
private _threat = _decision getOrDefault ["attackTargetPosition", []];
private _side = _objective getOrDefault ["side", sideUnknown];
private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
private _start = +_startPosition;

private _selectPosition = {
    params ["_preferred", "_postureName", "_roleName", "_threatPosition", "_radius"];
    private _selection = [_preferred, _postureName, _roleName, _threatPosition, _radius] call rav_fnc_selectTacticalPosition;
    private _position = _selection getOrDefault ["position", []];
    if (count _position < 2 && {(_preferred distance2D _centre3D) > 1}) then {
        // If a role-specific ring/offset is water or too steep, retry near the
        // objective before the assignment lifecycle applies its final fallback.
        private _centreSelection = [_centre3D, "HOLD", "GARRISON", [], 90] call rav_fnc_selectTacticalPosition;
        _position = _centreSelection getOrDefault ["position", []];
        _selection = _centreSelection;
    };

    // Evaluate a small number of lateral endpoint alternatives only when the
    // direct corridor is measurably exposed or obstructed by sampled terrain.
    if (count _position >= 2 && {count _start >= 2} && {(_start distance2D _position) > 100}) then {
        private _bestPosition = +_position;
        private _bestSelection = _selection;
        private _bestRoute = [_start, _position, _side, _roleName, _contacts] call rav_fnc_evaluateApproachRoute;
        private _bestCost = (_bestRoute getOrDefault ["score", 0]) + ((_position distance2D _preferred) * 0.035) - ((_selection getOrDefault ["score", 0]) * 0.06);

        if ((_bestRoute getOrDefault ["score", 0]) >= 7) then {
            private _dx = (_position select 0) - (_start select 0);
            private _dy = (_position select 1) - (_start select 1);
            private _length = sqrt ((_dx * _dx) + (_dy * _dy));
            if (_length > 1) then {
                private _perpendicular = [-(_dy / _length), _dx / _length];
                {
                    private _detourPreferred = [
                        (_position select 0) + ((_perpendicular select 0) * 65 * _x),
                        (_position select 1) + ((_perpendicular select 1) * 65 * _x),
                        _position select 2
                    ];
                    private _detourSelection = [_detourPreferred, _postureName, _roleName, _threatPosition, 35] call rav_fnc_selectTacticalPosition;
                    private _detourPosition = _detourSelection getOrDefault ["position", []];
                    if (count _detourPosition >= 2 && {(_detourPosition distance2D _position) >= 25}) then {
                        private _detourRoute = [_start, _detourPosition, _side, _roleName, _contacts] call rav_fnc_evaluateApproachRoute;
                        private _detourCost = (_detourRoute getOrDefault ["score", 1e6]) + ((_detourPosition distance2D _preferred) * 0.035) - ((_detourSelection getOrDefault ["score", 0]) * 0.06);
                        if (_detourCost < _bestCost) then {
                            _bestCost = _detourCost;
                            _bestPosition = +_detourPosition;
                            _bestSelection = _detourSelection;
                            _bestRoute = _detourRoute;
                        };
                    };
                } forEach [-1, 1];
            };
        };
        _position = _bestPosition;
        missionNamespace setVariable ["rav_last_approach_selection", createHashMapFromArray [
            ["role", _roleName],
            ["position", +_position],
            ["riskScore", _bestRoute getOrDefault ["score", 0]],
            ["directRouteSamples", _bestRoute getOrDefault ["sampleCount", 0]],
            ["visibleSamples", _bestRoute getOrDefault ["visibleSamples", 0]],
            ["waterSamples", _bestRoute getOrDefault ["waterSamples", 0]],
            ["updatedAt", diag_tickTime]
        ]];
    };
    _position
};

if (_posture isEqualTo "ATTACK") exitWith {
    private _target = _decision getOrDefault ["attackTargetPosition", []];
    private _confidence = _decision getOrDefault ["attackTargetConfidence", 0];
    if (count _target < 2 || {_confidence < 0.3}) exitWith {
        [_centre3D, "HOLD", "GARRISON", [], 65] call _selectPosition
    };
    private _target3D = +_target;
    if (count _target3D < 3) then {_target3D pushBack 0};

    if (_operationRole isEqualTo "SUPPORT") then {
        private _dx = (_target3D select 0) - (_centre3D select 0);
        private _dy = (_target3D select 1) - (_centre3D select 1);
        private _length = sqrt ((_dx * _dx) + (_dy * _dy));
        private _sideOffset = if ((floor _roleRank) mod 2 isEqualTo 0) then {1} else {-1};
        private _preferredSupport = if (_length < 1) then {+_target3D} else {
            [
                (_target3D select 0) - ((_dy / _length) * 180 * _sideOffset),
                (_target3D select 1) + ((_dx / _length) * 180 * _sideOffset),
                _target3D select 2
            ]
        };
        private _overwatch = [
            _preferredSupport,
            _centre3D,
            _target3D,
            _roleRank,
            _start,
            _side,
            _contacts
        ] call rav_fnc_selectOverwatchPosition;
        private _overwatchPosition = _overwatch getOrDefault ["position", []];
        if (count _overwatchPosition >= 2) then {
            _overwatchPosition
        } else {
            [_preferredSupport, "ATTACK", "SUPPORT", _target3D, 85] call _selectPosition
        }
    } else {
        if (_operationRole isEqualTo "RESERVE") then {
            private _dx = (_target3D select 0) - (_centre3D select 0);
            private _dy = (_target3D select 1) - (_centre3D select 1);
            private _length = sqrt ((_dx * _dx) + (_dy * _dy));
            private _reserveRank = ((floor _roleRank) - 2) max 0;
            private _sideOffset = if ((_reserveRank mod 2) isEqualTo 0) then {1} else {-1};
            private _lateral = (65 * (1 + floor (_reserveRank / 2))) min 195;
            private _reservePosition = if (_decision getOrDefault ["reserveCommitted", false]) then {
                // Once released, reserves form a staggered second line behind
                // the assault element rather than converging on the same track.
                private _commit = +_target3D;
                if (_length > 1) then {
                    _commit set [0, (_target3D select 0) - ((_dx / _length) * 145) - ((_dy / _length) * _lateral * _sideOffset)];
                    _commit set [1, (_target3D select 1) - ((_dy / _length) * 145) + ((_dx / _length) * _lateral * _sideOffset)];
                };
                _commit
            } else {
                private _staging = [
                    ((_centre3D select 0) + (_target3D select 0)) / 2,
                    ((_centre3D select 1) + (_target3D select 1)) / 2,
                    _target3D select 2
                ];
                if (_length > 1) then {
                    _staging set [0, (_staging select 0) - ((_dy / _length) * _lateral * _sideOffset)];
                    _staging set [1, (_staging select 1) + ((_dx / _length) * _lateral * _sideOffset)];
                };
                _staging
            };
            [_reservePosition, "ATTACK", "RESERVE", _target3D, 75] call _selectPosition
        } else {
            // ASSAULT elements stage short of the hostile last-known position.
            private _dx = (_target3D select 0) - (_centre3D select 0);
            private _dy = (_target3D select 1) - (_centre3D select 1);
            private _length = sqrt ((_dx * _dx) + (_dy * _dy));
            private _standoff = 65 min (_length * 0.25);
            private _assault = +_target3D;
            if (_length > 1) then {
                _assault set [0, (_target3D select 0) - ((_dx / _length) * _standoff)];
                _assault set [1, (_target3D select 1) - ((_dy / _length) * _standoff)];
            };
            [_assault, "ATTACK", "ASSAULT", _target3D, 90] call _selectPosition
        }
    }
};

if (_posture isEqualTo "DEFEND") exitWith {
    private _maxGroups = (_objective getOrDefault ["maxGroups", 2]) max 1;
    private _radius = ((_objective getOrDefault ["defenseRadius", 150]) max 75) min 600;
    private _slot = (floor _slotIndex) mod _maxGroups;
    private _angle = _slot * (360 / _maxGroups);
    private _candidate = [
        (_centre3D select 0) + ((sin _angle) * _radius),
        (_centre3D select 1) + ((cos _angle) * _radius),
        _centre3D select 2
    ];
    private _role = if (_operationRole isEqualTo "SECURITY") then {"SECURITY"} else {"DEFENDER"};
    [_candidate, "DEFEND", _role, _threat, 80] call _selectPosition
};

if (_posture isEqualTo "REINFORCE" && {_operationRole isEqualTo "RESERVE"}) exitWith {
    private _radius = 90 + ((((floor _roleRank) mod 3)) * 25);
    private _angle = (floor _roleRank) * 137.5;
    private _candidate = [
        (_centre3D select 0) + ((sin _angle) * _radius),
        (_centre3D select 1) + ((cos _angle) * _radius),
        _centre3D select 2
    ];
    [_candidate, "REINFORCE", "RESERVE", _threat, 65] call _selectPosition
};

private _defaultRole = if (_posture isEqualTo "REINFORCE") then {"ANCHOR"} else {"GARRISON"};
[_centre3D, _posture, _defaultRole, _threat, 65] call _selectPosition
