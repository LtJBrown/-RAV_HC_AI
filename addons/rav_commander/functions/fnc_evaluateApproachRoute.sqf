/*
    Scores a straight-line approach corridor using bounded terrain samples and
    the side's existing last-known hostile intelligence contacts.

    This is a route-risk heuristic, NOT engine pathfinding. It does not read
    hostile entities or claim that a waypoint can be physically traversed.

    [_startATL, _endATL, _friendlySide, _role, _contacts]
        call rav_fnc_evaluateApproachRoute

    Returns a HashMap with score, sample count, water/slope/road exposure,
    visible hostile-track samples, and cache metadata.
*/
if (!isServer) exitWith {createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]};
params [
    ["_startPosition", [], [[]]],
    ["_endPosition", [], [[]]],
    ["_friendlySide", sideUnknown, [west]],
    ["_role", "GARRISON", [""]],
    ["_contacts", [], [[]]]
];

if (count _startPosition < 2 || {count _endPosition < 2}) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "INVALID_ROUTE_POSITIONS"], ["score", 1e6]]
};

private _start = +_startPosition;
private _end = +_endPosition;
private _distance = _start distance2D _end;
if (_distance < 1) exitWith {
    createHashMapFromArray [["valid", true], ["reason", "ZERO_LENGTH_ROUTE"], ["score", 0], ["sampleCount", 0], ["visibleSamples", 0], ["waterSamples", 0], ["maxSlopePercent", 0], ["roadSamples", 0], ["computedAt", diag_tickTime]]
};

private _now = diag_tickTime;
private _midpoint = [((_start select 0) + (_end select 0)) / 2, ((_start select 1) + (_end select 1)) / 2, 0];
private _threatCandidates = [];
{
    private _contact = _x;
    private _contactSide = _contact getOrDefault ["side", sideUnknown];
    private _observerSide = _contact getOrDefault ["observerSide", sideUnknown];
    private _position = _contact getOrDefault ["position", []];
    private _confidence = ((_contact getOrDefault ["confidence", 0]) max 0) min 1;
    private _expiry = _contact getOrDefault ["expiresAt", 0];
    if (
        count _position >= 2 &&
        {_contactSide in [west, east, resistance]} &&
        {_contactSide isNotEqualTo _friendlySide} &&
        {_observerSide in [_friendlySide, sideUnknown]} &&
        {_confidence >= 0.35} &&
        {_expiry > _now} &&
        {_position distance2D _midpoint <= 2200}
    ) then {
        private _category = _contact getOrDefault ["category", "UNKNOWN"];
        private _classWeight = switch (_category) do {
            case "ARMORED": {1.35};
            case "AIR": {1.25};
            case "GROUND_VEHICLE": {1.15};
            case "STATIC_WEAPON": {1.1};
            default {1.0};
        };
        private _strength = (_contact getOrDefault ["strength", 1]) max 1;
        private _priority = _confidence * (1 + ((_strength min 8) * 0.08)) * _classWeight;
        _threatCandidates pushBack [-_priority, +_position, _confidence, _category, _contact getOrDefault ["id", ""]];
    };
} forEach _contacts;
_threatCandidates sort true;
if (count _threatCandidates > 3) then {_threatCandidates resize 3};

private _cacheContactSignature = _threatCandidates apply {
    private _position = _x select 1;
    format ["%1:%2:%3", _x select 4, round ((_position select 0) / 100), round ((_position select 1) / 100)]
};
private _cacheKey = format [
    "%1_%2_%3_%4_%5_%6_%7",
    round ((_start select 0) / 50), round ((_start select 1) / 50),
    round ((_end select 0) / 50), round ((_end select 1) / 50),
    str _friendlySide, _role, _cacheContactSignature joinString "|"
];

private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
_stats set ["approachQueries", (_stats getOrDefault ["approachQueries", 0]) + 1];
private _cache = missionNamespace getVariable ["rav_approach_route_cache", createHashMap];
private _cached = _cache getOrDefault [_cacheKey, createHashMap];
if (count _cached > 0 && {_now - (_cached getOrDefault ["computedAt", -1]) < 45}) exitWith {
    _stats set ["approachCacheHits", (_stats getOrDefault ["approachCacheHits", 0]) + 1];
    missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];
    _cached
};

private _sampleCount = ((ceil (_distance / 180)) max 3) min 6;
private _waterSamples = 0;
private _roadSamples = 0;
private _visibleSamples = 0;
private _maxSlope = 0;
private _riskScore = 0;
private _previousHeight = getTerrainHeightASL _start;
private _horizontalStep = _distance / (_sampleCount + 1);
private _roleRoadPenalty = if (_role in ["SUPPORT", "SECURITY", "DEFENDER"]) then {2.5} else {
    if (_role isEqualTo "RESERVE") then {0.8} else {1.4}
};

for "_sampleIndex" from 1 to _sampleCount do {
    private _fraction = _sampleIndex / (_sampleCount + 1);
    private _sample = [
        (_start select 0) + (((_end select 0) - (_start select 0)) * _fraction),
        (_start select 1) + (((_end select 1) - (_start select 1)) * _fraction),
        0
    ];
    private _height = getTerrainHeightASL _sample;
    private _slopePercent = (abs (_height - _previousHeight)) / (_horizontalStep max 1) * 100;
    _maxSlope = _maxSlope max _slopePercent;
    if (_slopePercent > 25) then {
        _riskScore = _riskScore + (((_slopePercent - 25) min 50) * 0.18);
    };
    if (surfaceIsWater _sample) then {
        _waterSamples = _waterSamples + 1;
        _riskScore = _riskScore + 28;
    };
    if (isOnRoad _sample) then {
        _roadSamples = _roadSamples + 1;
        _riskScore = _riskScore + _roleRoadPenalty;
    };

    private _sampleASL = [_sample select 0, _sample select 1, _height + 1.7];
    {
        private _threatPosition = _x select 1;
        private _threatHeight = getTerrainHeightASL _threatPosition;
        private _threatASL = [_threatPosition select 0, _threatPosition select 1, _threatHeight + 1.7];
        private _visibility = [objNull, "VIEW"] checkVisibility [_threatASL, _sampleASL];
        if (_visibility > 0.25) then {
            _visibleSamples = _visibleSamples + 1;
            private _category = _x select 3;
            private _categoryWeight = if (_category in ["ARMORED", "AIR", "STATIC_WEAPON"]) then {1.25} else {1};
            _riskScore = _riskScore + (_visibility * (_x select 2) * 4.5 * _categoryWeight);
        };
    } forEach _threatCandidates;
    _previousHeight = _height;
};

_stats set ["approachSamples", (_stats getOrDefault ["approachSamples", 0]) + _sampleCount];
_stats set ["approachWaterSamples", (_stats getOrDefault ["approachWaterSamples", 0]) + _waterSamples];
_stats set ["approachVisibleSamples", (_stats getOrDefault ["approachVisibleSamples", 0]) + _visibleSamples];
missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];

private _result = createHashMapFromArray [
    ["valid", true],
    ["reason", "SAMPLED_APPROACH_CORRIDOR"],
    ["score", _riskScore],
    ["distance", _distance],
    ["sampleCount", _sampleCount],
    ["visibleSamples", _visibleSamples],
    ["waterSamples", _waterSamples],
    ["roadSamples", _roadSamples],
    ["maxSlopePercent", _maxSlope],
    ["hostileTracksEvaluated", count _threatCandidates],
    ["computedAt", _now]
];
_cache set [_cacheKey, _result];
while {count _cache > 256} do {
    private _oldestKey = "";
    private _oldestTime = 1e12;
    {
        private _entry = _cache get _x;
        private _entryTime = _entry getOrDefault ["computedAt", 0];
        if (_entryTime < _oldestTime) then {_oldestTime = _entryTime; _oldestKey = _x};
    } forEach (keys _cache);
    if (_oldestKey isEqualTo "") exitWith {};
    _cache deleteAt _oldestKey;
};
missionNamespace setVariable ["rav_approach_route_cache", _cache];
_result
