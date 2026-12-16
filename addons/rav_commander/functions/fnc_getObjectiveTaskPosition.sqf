/*
    Resolves a terrain-aware tactical destination for one group/objective assignment.

    The geometry from coordinated operations defines the preferred task position.
    rav_fnc_selectTacticalPosition then scores nearby land candidates for water,
    slope, terrain cover, relative elevation, road exposure, and role-specific
    spacing from known hostile last-seen positions.

    Attack planning continues to use last-known intelligence tracks only.
    The selector does not inspect live hostile entities or claim path/LOS safety.

    [_objective, _posture, _slotIndex, _decision, _operationRole, _roleRank]
        call rav_fnc_getObjectiveTaskPosition
*/
if (!isServer) exitWith {[]};
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_posture", "HOLD", [""]],
    ["_slotIndex", 0, [0]],
    ["_decision", createHashMap, [createHashMap]],
    ["_operationRole", "", [""]],
    ["_roleRank", 0, [0]]
];

private _centre = _objective getOrDefault ["position", []];
if (count _centre < 2) exitWith {[]};
private _centre3D = +_centre;
if (count _centre3D < 3) then {_centre3D pushBack 0};
private _threat = _decision getOrDefault ["attackTargetPosition", []];

private _selectPosition = {
    params ["_preferred", "_postureName", "_roleName", "_threatPosition", "_radius"];
    private _selection = [_preferred, _postureName, _roleName, _threatPosition, _radius] call rav_fnc_selectTacticalPosition;
    private _position = _selection getOrDefault ["position", []];
    if (count _position < 2 && {(_preferred distance2D _centre3D) > 1}) then {
        // If the role's preferred ring/offset is water or too steep, try a safe
        // position near the objective before allowing the outer lifecycle fallback.
        private _centreSelection = [_centre3D, "HOLD", "GARRISON", [], 90] call rav_fnc_selectTacticalPosition;
        _position = _centreSelection getOrDefault ["position", []];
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
        if (_length < 1) exitWith {[_target3D, "ATTACK", "SUPPORT", _target3D, 80] call _selectPosition};
        private _side = if ((floor _roleRank) mod 2 isEqualTo 0) then {1} else {-1};
        private _offset = 180 * _side;
        private _support = [
            (_target3D select 0) - ((_dy / _length) * _offset),
            (_target3D select 1) + ((_dx / _length) * _offset),
            _target3D select 2
        ];
        [_support, "ATTACK", "SUPPORT", _target3D, 85] call _selectPosition
    } else {
        if (_operationRole isEqualTo "RESERVE") then {
            private _dx = (_target3D select 0) - (_centre3D select 0);
            private _dy = (_target3D select 1) - (_centre3D select 1);
            private _length = sqrt ((_dx * _dx) + (_dy * _dy));
            private _midpoint = [
                ((_centre3D select 0) + (_target3D select 0)) / 2,
                ((_centre3D select 1) + (_target3D select 1)) / 2,
                _target3D select 2
            ];
            if (_length > 1) then {
                private _reserveRank = ((floor _roleRank) - 1) max 1;
                private _side = if ((_reserveRank mod 2) isEqualTo 1) then {1} else {-1};
                private _lateral = (65 * (1 + floor ((_reserveRank - 1) / 2))) min 195;
                _midpoint set [0, (_midpoint select 0) - ((_dy / _length) * _lateral * _side)];
                _midpoint set [1, (_midpoint select 1) + ((_dx / _length) * _lateral * _side)];
            };
            [_midpoint, "ATTACK", "RESERVE", _target3D, 75] call _selectPosition
        } else {
            // ASSAULT elements stage short of the last-known position rather than
            // receiving a waypoint exactly on top of the reported enemy location.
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
