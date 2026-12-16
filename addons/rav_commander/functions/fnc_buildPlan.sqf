/*
    Builds a bounded objective-assignment plan while respecting persistent
    reservations. Tactical posture now changes the actual destination:
      DEFEND    -> distinct defensive ring slot
      REINFORCE -> objective centre
      ATTACK    -> best confidence-weighted last-known hostile track
      HOLD      -> objective centre for new assignments; existing positions
                   are preserved by the assignment lifecycle.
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
private _usedSlots = createHashMap;
private _plan = [];

{_capacity set [_x get "id", 0]} forEach _activeObjectives;

// Persistent assignments reserve capacity and preserve previously selected
// defensive slots. Pending releases still reserve capacity until cleanup.
{
    private _record = _assignments get _x;
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    private _objectiveId = _record getOrDefault ["objectiveId", ""];
    if (_status in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"] && {_objectiveId in (keys _capacity)}) then {
        _capacity set [_objectiveId, (_capacity getOrDefault [_objectiveId, 0]) + 1];
        private _slots = _usedSlots getOrDefault [_objectiveId, createHashMap];
        private _slot = _record getOrDefault ["defenseSlot", -1];
        if (_slot isEqualType 0 && {_slot >= 0}) then {_slots set [str _slot, true]};
        _usedSlots set [_objectiveId, _slots];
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
        {!(_group getVariable ["rav_is_reserve", false])} &&
        {!(_group getVariable ["rav_is_combat_asset", false])}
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
            private _bestDecision = createHashMap;
            private _bestTaskPosition = [];
            private _bestSlot = 0;
            private _bestScore = -1e10;

            {
                private _objective = _x;
                private _objectiveId = _objective get "id";
                private _assigned = _capacity getOrDefault [_objectiveId, 0];
                private _maxGroups = (_objective getOrDefault ["maxGroups", 2]) max 1;
                private _objectivePosition = _objective get "position";
                private _distance = _groupPos distance2D _objectivePosition;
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
                    private _posture = _decision getOrDefault ["posture", "HOLD"];
                    private _slots = _usedSlots getOrDefault [_objectiveId, createHashMap];
                    private _slot = 0;
                    while {_slot < _maxGroups && {_slots getOrDefault [str _slot, false]}} do {_slot = _slot + 1};
                    private _taskPosition = if (_slot < _maxGroups) then {
                        [_objective, _posture, _slot, _decision, "", _slot, _groupPos] call rav_fnc_getObjectiveTaskPosition
                    } else {[]};
                    if (count _taskPosition >= 2) then {
                        private _taskDistance = _groupPos distance2D _taskPosition;
                        private _fillRatio = _assigned / _maxGroups;
                        private _score = _priority + (_urgency * 0.65) - (_taskDistance / 1000) - (_fillRatio * 20);
                        if (_score > _bestScore) then {
                            _bestScore = _score;
                            _bestObjective = _objective;
                            _bestDecision = _decision;
                            _bestTaskPosition = +_taskPosition;
                            _bestSlot = _slot;
                        };
                    };
                };
            } forEach _activeObjectives;

            if (count _bestObjective > 0) then {
                private _objectiveId = _bestObjective get "id";
                _capacity set [_objectiveId, (_capacity getOrDefault [_objectiveId, 0]) + 1];
                private _slots = _usedSlots getOrDefault [_objectiveId, createHashMap];
                _slots set [str _bestSlot, true];
                _usedSlots set [_objectiveId, _slots];
                private _posture = _bestDecision getOrDefault ["posture", "HOLD"];
                _plan pushBack createHashMapFromArray [
                    ["group", _group],
                    ["groupKey", _groupKey],
                    ["side", _side],
                    ["objectiveId", _objectiveId],
                    ["position", +_bestTaskPosition],
                    ["objectivePosition", +(_bestObjective get "position")],
                    ["defenseSlot", _bestSlot],
                    ["completionRadius", _bestObjective getOrDefault ["completionRadius", 100]],
                    ["score", _bestScore],
                    ["posture", _posture],
                    ["attackTargetId", _bestDecision getOrDefault ["attackTargetId", ""]],
                    ["decisionReason", _bestDecision getOrDefault ["reason", ""]]
                ];
            };
        };
    };
} forEach (_snapshot getOrDefault ["groups", []]);

_plan
