/*
    Selects a terrain-adjusted support/overwatch location with approximate
    line-of-sight to the hostile last-known track.

    The target is an intelligence coordinate, not a live hostile object. The
    visibility test is a planning aid; it does not model optics, weather,
    weapon ballistics, actual enemy occupancy, or suppressive-fire capability.

    [_preferred, _objective, _threat, _roleRank, _start, _side, _contacts]
        call rav_fnc_selectOverwatchPosition
*/
if (!isServer) exitWith {createHashMapFromArray [["position", []], ["reason", "SERVER_ONLY"]]};
params [
    ["_preferredPosition", [], [[]]],
    ["_objectivePosition", [], [[]]],
    ["_threatPosition", [], [[]]],
    ["_roleRank", 0, [0]],
    ["_startPosition", [], [[]]],
    ["_friendlySide", sideUnknown, [west]],
    ["_contacts", [], [[]]]
];

if (count _preferredPosition < 2 || {count _objectivePosition < 2} || {count _threatPosition < 2}) exitWith {
    createHashMapFromArray [["position", +_preferredPosition], ["reason", "INVALID_OVERWATCH_INPUT"], ["visibility", 0], ["score", -1e6]]
};

private _now = diag_tickTime;
private _threat = +_threatPosition;
private _objective = +_objectivePosition;
private _preferred = +_preferredPosition;
private _start = +_startPosition;
private _startKey = if (count _start >= 2) then {
    format ["%1_%2", round ((_start select 0) / 100), round ((_start select 1) / 100)]
} else {"NO_START"};
private _intelKeyParts = [];
{
    private _contact = _x;
    private _contactPosition = _contact getOrDefault ["position", []];
    private _observerSide = _contact getOrDefault ["observerSide", sideUnknown];
    private _contactSide = _contact getOrDefault ["side", sideUnknown];
    if (count _contactPosition >= 2 && {_observerSide in [_friendlySide, sideUnknown]} && {_contactSide isNotEqualTo _friendlySide}) then {
        _intelKeyParts pushBack format [
            "%1:%2:%3:%4",
            _contact getOrDefault ["id", ""],
            round (((_contact getOrDefault ["confidence", 0]) max 0) * 10),
            round ((_contactPosition select 0) / 100),
            round ((_contactPosition select 1) / 100)
        ];
    };
} forEach _contacts;
_intelKeyParts sort true;
if (count _intelKeyParts > 3) then {_intelKeyParts resize 3};
private _cacheKey = format [
    "%1_%2_%3_%4_%5_%6_%7_%8_%9",
    round ((_threat select 0) / 25), round ((_threat select 1) / 25),
    round ((_objective select 0) / 50), round ((_objective select 1) / 50),
    round ((_preferred select 0) / 50), round ((_preferred select 1) / 50),
    str _friendlySide, _startKey, _intelKeyParts joinString "|"
];
private _stats = missionNamespace getVariable ["rav_positioning_cycle_stats", createHashMap];
_stats set ["overwatchQueries", (_stats getOrDefault ["overwatchQueries", 0]) + 1];
private _cache = missionNamespace getVariable ["rav_overwatch_position_cache", createHashMap];
private _cached = _cache getOrDefault [_cacheKey, createHashMap];
if (count _cached > 0 && {_now - (_cached getOrDefault ["computedAt", -1]) < 90}) exitWith {
    _stats set ["overwatchCacheHits", (_stats getOrDefault ["overwatchCacheHits", 0]) + 1];
    missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];
    _cached
};

private _dx = (_objective select 0) - (_threat select 0);
private _dy = (_objective select 1) - (_threat select 1);
private _length = sqrt ((_dx * _dx) + (_dy * _dy));
if (_length < 1) exitWith {
    createHashMapFromArray [["position", []], ["reason", "OBJECTIVE_TOO_CLOSE_TO_TRACK"], ["visibility", 0], ["score", -1e6]]
};
private _towardObjective = [_dx / _length, _dy / _length];
private _lateral = [-(_towardObjective select 1), _towardObjective select 0];
private _base = [
    (_threat select 0) + ((_towardObjective select 0) * 185),
    (_threat select 1) + ((_towardObjective select 1) * 185),
    0
];
private _offsets = [-150, -90, -30, 30, 90, 150];
private _candidatePreferences = [+_preferred];
{
    _candidatePreferences pushBack [
        (_base select 0) + ((_lateral select 0) * _x),
        (_base select 1) + ((_lateral select 1) * _x),
        0
    ];
} forEach _offsets;

private _targetHeight = getTerrainHeightASL _threat;
private _targetASL = [_threat select 0, _threat select 1, _targetHeight + 1.7];
private _bestPosition = [];
private _bestScore = -1e12;
private _bestVisibility = 0;
private _bestTerrain = createHashMap;
private _visibleCandidates = 0;
private _evaluated = 0;
private _seen = [];

{
    private _selection = [_x, "ATTACK", "SUPPORT", _threat, 45] call rav_fnc_selectTacticalPosition;
    private _position = _selection getOrDefault ["position", []];
    if (count _position >= 2 && {(_seen findIf {(_x distance2D _position) < 20}) < 0}) then {
        _seen pushBack +_position;
        _evaluated = _evaluated + 1;
        private _candidateHeight = getTerrainHeightASL _position;
        private _candidateASL = [_position select 0, _position select 1, _candidateHeight + 1.7];
        private _visibility = [objNull, "VIEW"] checkVisibility [_candidateASL, _targetASL];
        if (_visibility > 0.15) then {_visibleCandidates = _visibleCandidates + 1};
        private _cover = _selection getOrDefault ["coverCount", 0];
        private _slope = _selection getOrDefault ["slopePercent", 45];
        private _range = _position distance2D _threat;
        private _routeRisk = 0;
        // Corridor visibility is only worth sampling after the candidate has
        // a usable approximate view of the selected last-known track.
        if (count _start >= 2 && {_visibility > 0.15}) then {
            private _route = [_start, _position, _friendlySide, "SUPPORT", _contacts] call rav_fnc_evaluateApproachRoute;
            _routeRisk = _route getOrDefault ["score", 0];
        };
        private _preferredPenalty = (_position distance2D _preferred) * 0.025;
        private _rangePenalty = abs (_range - 190) * 0.055;
        private _score = (_visibility * 42) + (_cover * 1.8) - (_slope * 0.35) - _preferredPenalty - _rangePenalty - (_routeRisk * 0.8);
        if (_score > _bestScore) then {
            _bestScore = _score;
            _bestPosition = +_position;
            _bestVisibility = _visibility;
            _bestTerrain = _selection;
        };
    };
} forEach _candidatePreferences;

private _reason = "OVERWATCH_WITH_APPROXIMATE_LINE_OF_SIGHT";
if (count _bestPosition < 2) then {
    private _fallback = [_preferred, "ATTACK", "SUPPORT", _threat, 45] call rav_fnc_selectTacticalPosition;
    _bestPosition = _fallback getOrDefault ["position", +_preferred];
    _bestTerrain = _fallback;
    _bestVisibility = 0;
    _bestScore = -1e6;
    _reason = "NO_CLEAR_LAST_KNOWN_LINE_OF_SIGHT";
    _stats set ["overwatchNoLOS", (_stats getOrDefault ["overwatchNoLOS", 0]) + 1];
} else {
    if (_bestVisibility <= 0.15) then {
        _reason = "NO_CLEAR_LAST_KNOWN_LINE_OF_SIGHT";
        _stats set ["overwatchNoLOS", (_stats getOrDefault ["overwatchNoLOS", 0]) + 1];
    };
};

_stats set ["overwatchCandidatesEvaluated", (_stats getOrDefault ["overwatchCandidatesEvaluated", 0]) + _evaluated];
_stats set ["overwatchCandidatesVisible", (_stats getOrDefault ["overwatchCandidatesVisible", 0]) + _visibleCandidates];
missionNamespace setVariable ["rav_positioning_cycle_stats", _stats];

private _result = createHashMapFromArray [
    ["position", _bestPosition],
    ["reason", _reason],
    ["visibility", _bestVisibility],
    ["score", _bestScore],
    ["coverCount", _bestTerrain getOrDefault ["coverCount", 0]],
    ["slopePercent", _bestTerrain getOrDefault ["slopePercent", 1000]],
    ["candidatesEvaluated", _evaluated],
    ["visibleCandidates", _visibleCandidates],
    ["computedAt", _now]
];
_cache set [_cacheKey, _result];
while {count _cache > 128} do {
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
missionNamespace setVariable ["rav_overwatch_position_cache", _cache];
_result
