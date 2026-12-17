/*
    Rebuild the side instance's strategic picture from registered sector zones.
    Sector control is an explicit server-side campaign mechanic based on force
    presence inside a defined zone; it is not an intelligence contact system.
*/
if (!isServer) exitWith {createHashMap};
private _definitions = missionNamespace getVariable ["rav_sector_definitions", createHashMap];
private _states = missionNamespace getVariable ["rav_sector_control_state", createHashMap];
private _now = diag_tickTime;
private _sideId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_sideId, createHashMap];
private _commanderSide = _instance getOrDefault ["side", sideUnknown];
private _picture = createHashMap;

{
    private _sectorId = _x;
    private _definition = _definitions get _sectorId;
    private _position = _definition getOrDefault ["position", []];
    private _radius = _definition getOrDefault ["radius", 800];
    private _presence = createHashMap;
    if (count _position >= 2) then {
        {
            private _group = _x;
            private _groupSide = side _group;
            private _leader = leader _group;
            if (
                !isNull _group && {!isNull _leader} && {alive _leader} &&
                {_groupSide in [west, east, resistance]} &&
                {{alive _x} count units _group > 0} &&
                {(getPosATL _leader) distance2D _position <= _radius}
            ) then {
                private _units = {alive _x} count units _group;
                private _vehicles = [];
                {
                    private _vehicle = vehicle _x;
                    if (_vehicle isNotEqualTo _x && {_vehicle isKindOf "AllVehicles"} && {alive _vehicle}) then {
                        _vehicles pushBackUnique _vehicle;
                    };
                } forEach units _group;
                private _score = _units + (count _vehicles * 2);
                private _key = str _groupSide;
                private _record = _presence getOrDefault [_key, createHashMapFromArray [
                    ["side", _groupSide], ["strength", 0], ["groups", 0], ["units", 0], ["vehicles", 0]
                ]];
                _record set ["strength", (_record get "strength") + _score];
                _record set ["groups", (_record get "groups") + 1];
                _record set ["units", (_record get "units") + _units];
                _record set ["vehicles", (_record get "vehicles") + count _vehicles];
                _presence set [_key, _record];
            };
        } forEach allGroups;
    };

    private _ranked = [];
    {
        private _presenceRecord = _presence get _x;
        _ranked pushBack [-(_presenceRecord getOrDefault ["strength", 0]), _x];
    } forEach (keys _presence);
    _ranked sort true;
    private _previous = _states getOrDefault [_sectorId, createHashMap];
    private _owner = _previous getOrDefault ["owner", _definition getOrDefault ["initialOwner", sideUnknown]];
    private _captureSide = sideUnknown;
    private _captureProgress = 0;
    private _captureStartedAt = -1;
    private _status = if (_owner isEqualTo sideUnknown) then {"NEUTRAL"} else {"UNGUARDED"};

    if (count _ranked > 1) then {
        _status = "CONTESTED";
        // Active opposition interrupts an uncontested capture timer.
        _captureProgress = 0;
    } else {
        if (count _ranked isEqualTo 1) then {
            private _candidateKey = (_ranked select 0) select 1;
            private _candidateRecord = _presence get _candidateKey;
            private _candidateSide = _candidateRecord get "side";
            if (_candidateSide isEqualTo _owner) then {
                _status = "CONTROLLED";
                _captureProgress = 1;
            } else {
                _captureSide = _candidateSide;
                private _oldCaptureSide = _previous getOrDefault ["captureSide", sideUnknown];
                _captureStartedAt = if (_oldCaptureSide isEqualTo _candidateSide) then {
                    _previous getOrDefault ["captureStartedAt", _now]
                } else {_now};
                private _duration = _definition getOrDefault ["captureDuration", 120];
                _captureProgress = (((_now - _captureStartedAt) / _duration) max 0) min 1;
                _status = "CAPTURING";
                if (_captureProgress >= 1) then {
                    _owner = _candidateSide;
                    _captureSide = sideUnknown;
                    _captureStartedAt = -1;
                    _status = "CONTROLLED";
                };
            };
        } else {
            _captureSide = sideUnknown;
            _captureStartedAt = -1;
        };
    };

    private _sectorState = createHashMapFromArray [
        ["id", _sectorId], ["position", +_position], ["radius", _radius],
        ["priority", _definition getOrDefault ["priority", 50]], ["owner", _owner],
        ["status", _status], ["captureSide", _captureSide], ["captureProgress", _captureProgress],
        ["captureStartedAt", _captureStartedAt], ["presence", _presence], ["updatedAt", _now]
    ];
    _states set [_sectorId, _sectorState];
    _picture set [_sectorId, _sectorState];
} forEach (keys _definitions);

// Side-specific frontline anchors are summaries of sector control, not enemy sensor data.
private _friendlyPositions = [];
private _enemyPositions = [];
private _contestedPositions = [];
{
    private _sectorState = _picture get _x;
    private _owner = _sectorState getOrDefault ["owner", sideUnknown];
    private _sectorPosition = _sectorState getOrDefault ["position", []];
    if (count _sectorPosition >= 2) then {
        if (_owner isEqualTo _commanderSide) then {_friendlyPositions pushBack _sectorPosition;};
        if (_owner in [west, east, resistance] && {_owner isNotEqualTo _commanderSide}) then {_enemyPositions pushBack _sectorPosition;};
        if ((_sectorState getOrDefault ["status", ""]) isEqualTo "CONTESTED" || {(_sectorState getOrDefault ["status", ""]) isEqualTo "CAPTURING"}) then {
            _contestedPositions pushBack _sectorPosition;
        };
    };
} forEach (keys _picture);
private _getCentroid = {
    params ["_positions"];
    if (count _positions isEqualTo 0) exitWith {[]};
    private _sumX = 0; private _sumY = 0; private _sumZ = 0;
    { _sumX = _sumX + (_x select 0); _sumY = _sumY + (_x select 1); _sumZ = _sumZ + (_x param [2, 0]); } forEach _positions;
    [_sumX / count _positions, _sumY / count _positions, _sumZ / count _positions]
};
private _frontline = createHashMapFromArray [
    ["friendlyAnchor", [_friendlyPositions] call _getCentroid],
    ["enemyAnchor", [_enemyPositions] call _getCentroid],
    ["contestedAnchor", [_contestedPositions] call _getCentroid],
    ["friendlySectors", count _friendlyPositions],
    ["enemySectors", count _enemyPositions],
    ["contestedSectors", count _contestedPositions],
    ["updatedAt", _now]
];

// Feed sector pressure into objective priority without destroying mission base priority.
private _objectives = missionNamespace getVariable ["rav_objectives", []];
{
    private _objective = _x;
    private _objectiveSide = _objective getOrDefault ["side", sideUnknown];
    if (_objectiveSide isEqualTo _commanderSide) then {
        private _objectivePosition = _objective getOrDefault ["position", []];
        if (count _objectivePosition >= 2) then {
            private _nearestId = "";
            private _nearest = 1e10;
            {
                private _sectorState = _picture get _x;
                private _sectorPosition = _sectorState getOrDefault ["position", []];
                if (count _sectorPosition >= 2) then {
                    private _distance = _objectivePosition distance2D _sectorPosition;
                    if (_distance <= ((_sectorState getOrDefault ["radius", 800]) + 1500) && {_distance < _nearest}) then {
                        _nearest = _distance;
                        _nearestId = _x;
                    };
                };
            } forEach (keys _picture);
            private _basePriority = _objective getOrDefault ["basePriority", _objective getOrDefault ["priority", 50]];
            _objective set ["basePriority", _basePriority];
            private _bonus = 0;
            if (_nearestId isNotEqualTo "") then {
                private _sectorState = _picture get _nearestId;
                private _owner = _sectorState getOrDefault ["owner", sideUnknown];
                private _status = _sectorState getOrDefault ["status", "NEUTRAL"];
                if (_status in ["CONTESTED", "CAPTURING"] || {_owner in [west, east, resistance] && {_owner isNotEqualTo _commanderSide}}) then {
                    _bonus = (_sectorState getOrDefault ["priority", 50]) * 0.25;
                };
                _objective set ["strategicSectorId", _nearestId];
            } else {
                _objective set ["strategicSectorId", ""];
            };
            _objective set ["priority", ((_basePriority + _bonus) max 0) min 100];
        };
    };
} forEach _objectives;
missionNamespace setVariable ["rav_objectives", _objectives];
missionNamespace setVariable ["rav_sector_control_state", _states];
missionNamespace setVariable ["rav_sector_states", _states];
missionNamespace setVariable ["rav_strategic_frontline", _frontline];
missionNamespace setVariable ["rav_strategic_picture", _picture];
createHashMapFromArray [
    ["sectorsTracked", count _picture], ["friendlySectors", count _friendlyPositions],
    ["enemySectors", count _enemyPositions], ["contestedSectors", count _contestedPositions],
    ["frontline", _frontline], ["updatedAt", _now]
]
