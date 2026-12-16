/*
    Builds a bounded objective-assignment plan.

    Existing RAV assignments reserve objective capacity across cycles. A group
    with an ACTIVE, ARRIVED, WAIT_LOCALITY, or pending-release task is not
    assigned a second objective. Failed assignments respect their retry delay
    for the same objective but may be considered for a different objective.
*/
if (!isServer) exitWith {[]};
params [
    ["_snapshot", createHashMap, [createHashMap]],
    ["_objectives", [], [[]]]
];

private _now = diag_tickTime;
private _activeObjectives = _objectives select {
    (_x getOrDefault ["status", "active"]) isEqualTo "active" &&
    {(_x getOrDefault ["id", ""]) isNotEqualTo ""} &&
    {count (_x getOrDefault ["position", []]) >= 2}
};
private _decisions = missionNamespace getVariable ["rav_tactical_decisions", createHashMap];
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _capacity = createHashMap;
private _plan = [];

{
    _capacity set [_x get "id", 0];
} forEach _activeObjectives;

// Count retained assignments first so capacity does not reset every cycle.
{
    private _record = _assignments get _x;
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    private _objectiveId = _record getOrDefault ["objectiveId", ""];
    if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"] && {_objectiveId in (keys _capacity)}) then {
        _capacity set [_objectiveId, (_capacity getOrDefault [_objectiveId, 0]) + 1];
    };
} forEach (keys _assignments);

{
    private _record = _x;
    private _group = _record getOrDefault ["group", grpNull];

    if (
        !isNull _group &&
        {local _group} &&
        {{alive _x} count units _group > 0} &&
        {{isPlayer _x} count units _group isEqualTo 0} &&
        {!(_group getVariable ["rav_is_reserve", false])}
    ) then {
        private _groupKey = [_group] call rav_fnc_getGroupKey;
        private _existing = _assignments getOrDefault [_groupKey, createHashMap];
        private _existingStatus = _existing getOrDefault ["status", ""];

        if !(_existingStatus in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"]) then {
            private _side = _record get "side";
            private _groupPos = _record get "position";
            private _failedObjective = _existing getOrDefault ["objectiveId", ""];
            private _retryAfter = _existing getOrDefault ["retryAfter", 0];
            private _bestObjective = createHashMap;
            private _bestScore = -1e10;

            {
                private _objective = _x;
                private _objectiveId = _objective get "id";
                private _assigned = _capacity getOrDefault [_objectiveId, 0];
                private _maxGroups = _objective getOrDefault ["maxGroups", 2];
                private _targetPos = _objective get "position";
                private _distance = _groupPos distance2D _targetPos;
                private _maxDistance = _objective getOrDefault ["maxDistance", 10000];
                private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
                private _urgency = _decision getOrDefault ["urgency", 0];
                private _priority = _objective getOrDefault ["priority", 50];
                private _cooldownActive = _objectiveId isEqualTo _failedObjective && {_now < _retryAfter};

                if (
                    _side isEqualTo (_objective get "side") &&
                    {_assigned < _maxGroups} &&
                    {_distance <= _maxDistance} &&
                    {!_cooldownActive}
                ) then {
                    private _fillRatio = _assigned / (_maxGroups max 1);
                    private _score = _priority + (_urgency * 0.65) - (_distance / 1000) - (_fillRatio * 20);

                    if (_score > _bestScore) then {
                        _bestScore = _score;
                        _bestObjective = _objective;
                    };
                };
            } forEach _activeObjectives;

            if (count _bestObjective > 0) then {
                private _objectiveId = _bestObjective get "id";
                _capacity set [_objectiveId, (_capacity getOrDefault [_objectiveId, 0]) + 1];
                private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
                _plan pushBack createHashMapFromArray [
                    ["group", _group],
                    ["groupKey", _groupKey],
                    ["side", _side],
                    ["objectiveId", _objectiveId],
                    ["position", +(_bestObjective get "position")],
                    ["completionRadius", _bestObjective getOrDefault ["completionRadius", 100]],
                    ["score", _bestScore],
                    ["posture", _decision getOrDefault ["posture", "HOLD"]]
                ];
            };
        };
    };
} forEach (_snapshot getOrDefault ["groups", []]);

_plan
