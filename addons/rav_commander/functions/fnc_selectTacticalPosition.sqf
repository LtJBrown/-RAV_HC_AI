/*
    Selects a terrain-aware position near a role's preferred destination.

    The selector evaluates a bounded set of nearby land candidates using:
      - water exclusion;
      - local terrain slope;
      - nearby terrain cover objects (buildings, trees, bushes, rocks, walls);
      - relative elevation;
      - role-specific distance to the desired position and hostile track;
      - road exposure penalties for defensive elements.

    It is deliberately conservative: it does not claim line-of-sight, ballistic,
    or pathfinding solutions. All positions remain approximate waypoint goals.

    [_desiredPosition, _posture, _role, _threatPosition, _searchRadius]
        call rav_fnc_selectTacticalPosition

    Returns a HashMap with position, score, terrain metrics, and fallback state.
    Results are cached because terrain itself is static and selection may be
    requested repeatedly during assignment/coordination cycles.
*/
if (!isServer) exitWith {createHashMapFromArray [["position", []], ["reason", "SERVER_ONLY"]]};
params [
    ["_desiredPosition", [], [[]]],
    ["_posture", "HOLD", [""]],
    ["_role", "GARRISON", [""]],
    ["_threatPosition", [], [[]]],
    ["_searchRadius", 70, [0]]
];

if (count _desiredPosition < 2) exitWith {
    createHashMapFromArray [["position", []], ["reason", "INVALID_DESIRED_POSITION"]]
};

private _desired = +_desiredPosition;
if (count _desired < 3) then {_desired pushBack 0};
_searchRadius = (_searchRadius max 20) min 125;

private _threat = [];
if (count _threatPosition >= 2) then {
    _threat = +_threatPosition;
    if (count _threat < 3) then {_threat pushBack 0};
};

private _threatKey = "NONE";
if (count _threat >= 2) then {
    _threatKey = format ["%1_%2", round ((_threat select 0) / 50), round ((_threat select 1) / 50)];
};
private _cacheKey = format [
    "%1_%2_%3_%4_%5_%6_%7",
    round ((_desired select 0) / 5),
    round ((_desired select 1) / 5),
    _posture,
    _role,
    round (_searchRadius / 5),
    _threatKey,
    worldSize
];

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
if (count _stats isEqualTo 0) then {
    _stats = createHashMapFromArray [
        ["queries", 0], ["cacheHits", 0], ["candidatesEvaluated", 0],
        ["waterRejected", 0], ["slopeRejected", 0], ["noSafeCandidate", 0]
    ];
};
_stats set ["queries", (_stats getOrDefault ["queries", 0]) + 1];

private _cache = missionNamespace getVariable ["rav_tactical_position_cache", createHashMap];
private _cached = _cache getOrDefault [_cacheKey, createHashMap];
if (count _cached > 0 && {diag_tickTime - (_cached getOrDefault ["computedAt", -1]) < 1800}) exitWith {
    _stats set ["cacheHits", (_stats getOrDefault ["cacheHits", 0]) + 1];
    missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];
    _cached
};

private _worldLimit = worldSize;
private _baseHeight = getTerrainHeightASL _desired;
private _candidates = [_desired];
for "_ring" from 1 to 2 do {
    private _ringRadius = _searchRadius * (_ring / 2);
    for "_direction" from 0 to 7 do {
        private _angle = _direction * 45;
        _candidates pushBack [
            (_desired select 0) + (sin _angle) * _ringRadius,
            (_desired select 1) + (cos _angle) * _ringRadius,
            _desired select 2
        ];
    };
};

private _coverTypes = ["BUILDING", "HOUSE", "BUNKER", "TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "WALL", "HIDE"];
private _bestPosition = [];
private _bestScore = -1e12;
private _bestCover = 0;
private _bestSlope = 1000;
private _bestElevation = 0;
private _bestStructurePenalty = 0;
private _waterRejected = 0;
private _slopeRejected = 0;
private _evaluated = 0;

private _coverWeight = switch (_role) do {
    case "SECURITY": {3.0};
    case "DEFENDER": {3.4};
    case "SUPPORT": {2.8};
    case "RESERVE": {2.2};
    case "ASSAULT": {1.7};
    case "ANCHOR": {2.4};
    default {2.0};
};
private _slopeWeight = if (_role in ["ASSAULT", "SECURITY", "DEFENDER"]) then {0.9} else {0.7};
private _elevationWeight = if (_posture isEqualTo "DEFEND") then {0.32} else {0.16};

{
    private _candidate = _x;
    private _xPos = _candidate select 0;
    private _yPos = _candidate select 1;
    private _insideWorld = _worldLimit <= 0 || {
        _xPos >= 12 && {_yPos >= 12} && {_xPos <= (_worldLimit - 12)} && {_yPos <= (_worldLimit - 12)}
    };

    if (_insideWorld) then {
        if (surfaceIsWater _candidate) then {
            _waterRejected = _waterRejected + 1;
        } else {
            _evaluated = _evaluated + 1;
            private _height = getTerrainHeightASL _candidate;
            private _heightEast = getTerrainHeightASL [_xPos + 10, _yPos];
            private _heightWest = getTerrainHeightASL [_xPos - 10, _yPos];
            private _heightNorth = getTerrainHeightASL [_xPos, _yPos + 10];
            private _heightSouth = getTerrainHeightASL [_xPos, _yPos - 10];
            private _slopeX = (_heightEast - _heightWest) / 20;
            private _slopeY = (_heightNorth - _heightSouth) / 20;
            private _slopePercent = sqrt ((_slopeX * _slopeX) + (_slopeY * _slopeY)) * 100;

            if (_slopePercent > 45) then {
                _slopeRejected = _slopeRejected + 1;
            } else {
                private _coverObjects = nearestTerrainObjects [_candidate, _coverTypes, 24, false, true];
                private _coverCount = (count _coverObjects) min 10;
                private _nearStructures = nearestTerrainObjects [_candidate, ["BUILDING", "HOUSE", "BUNKER"], 14, false, true];
                private _structurePenalty = 0;
                {
                    private _structureDistance = _candidate distance2D (getPosATL _x);
                    if (_structureDistance < 8) then {
                        _structurePenalty = _structurePenalty + ((8 - _structureDistance) * 1.5);
                    };
                } forEach _nearStructures;
                private _distancePenalty = (_candidate distance2D _desired) * 0.18;
                private _elevationDelta = ((_height - _baseHeight) max (-15)) min 25;
                private _score =
                    (_coverCount * _coverWeight)
                    - (_slopePercent * _slopeWeight)
                    + (_elevationDelta * _elevationWeight)
                    - _distancePenalty
                    - _structurePenalty;

                if (isOnRoad _candidate) then {
                    if (_posture isEqualTo "DEFEND" || {_role in ["SECURITY", "DEFENDER", "SUPPORT"]}) then {
                        _score = _score - 5;
                    } else {
                        _score = _score - 1;
                    };
                };

                if (count _threat >= 2) then {
                    private _threatDistance = _candidate distance2D _threat;
                    switch (_role) do {
                        case "ASSAULT": {
                            if (_threatDistance < 45) then {
                                _score = _score - ((45 - _threatDistance) * 0.7);
                            };
                        };
                        case "SUPPORT": {
                            _score = _score - (abs (_threatDistance - 180) * 0.035);
                        };
                        case "RESERVE": {
                            _score = _score - (abs (_threatDistance - 240) * 0.018);
                        };
                    };
                };

                if (_score > _bestScore) then {
                    _bestScore = _score;
                    _bestPosition = +_candidate;
                    _bestCover = _coverCount;
                    _bestSlope = _slopePercent;
                    _bestElevation = _elevationDelta;
                    _bestStructurePenalty = _structurePenalty;
                };
            };
        };
    };
} forEach _candidates;

private _usedFallback = false;
private _reason = "TERRAIN_SCORE";
if (count _bestPosition < 2) then {
    _stats set ["noSafeCandidate", (_stats getOrDefault ["noSafeCandidate", 0]) + 1];
    _reason = "NO_SAFE_LAND_CANDIDATE";
};

_stats set ["candidatesEvaluated", (_stats getOrDefault ["candidatesEvaluated", 0]) + _evaluated];
_stats set ["waterRejected", (_stats getOrDefault ["waterRejected", 0]) + _waterRejected];
_stats set ["slopeRejected", (_stats getOrDefault ["slopeRejected", 0]) + _slopeRejected];
missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];

private _result = createHashMapFromArray [
    ["position", _bestPosition],
    ["score", _bestScore],
    ["coverCount", _bestCover],
    ["slopePercent", _bestSlope],
    ["elevationDelta", _bestElevation],
    ["structurePenalty", _bestStructurePenalty],
    ["candidatesEvaluated", _evaluated],
    ["waterRejected", _waterRejected],
    ["slopeRejected", _slopeRejected],
    ["fallbackUsed", _usedFallback],
    ["reason", _reason],
    ["computedAt", diag_tickTime]
];
_cache set [_cacheKey, _result];

// Keep the cache bounded in long-running missions.
while {count _cache > 256} do {
    private _oldestKey = "";
    private _oldestTime = 1e12;
    {
        private _entry = _cache get _x;
        private _entryTime = _entry getOrDefault ["computedAt", 0];
        if (_entryTime < _oldestTime) then {
            _oldestTime = _entryTime;
            _oldestKey = _x;
        };
    } forEach (keys _cache);
    if (_oldestKey isEqualTo "") exitWith {};
    _cache deleteAt _oldestKey;
};
missionNamespace setVariable ["rav_tactical_position_cache", _cache];
_result
