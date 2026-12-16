/*
    Produces a conservative movement plan for server-local, AI-only groups.
    Assignments account for mission priority and the current tactical urgency.
    No waypoints are created here; execution is a separate validated step.
*/
if (!isServer) exitWith { [] };

params [
    ["_snapshot", createHashMap, [createHashMap]],
    ["_objectives", [], [[]]]
];

private _decisions = missionNamespace getVariable ["rav_tactical_decisions", createHashMap];
private _capacity = createHashMap;
private _plan = [];

{
    _capacity set [_x get "id", 0];
} forEach _objectives;

{
    private _record = _x;
    private _group = _record get "group";

    if (
        !isNull _group &&
        { local _group } &&
        { { alive _x } count units _group > 0 } &&
        { { isPlayer _x } count units _group isEqualTo 0 }
    ) then {
        private _side = _record get "side";
        private _groupPos = getPosATL leader _group;
        private _bestObjective = createHashMap;
        private _bestScore = -1e10;

        {
            private _objective = _x;
            private _objectiveSide = _objective get "side";
            private _objectiveId = _objective get "id";
            private _assigned = _capacity getOrDefault [_objectiveId, 0];
            private _maxGroups = _objective getOrDefault ["maxGroups", 2];
            private _targetPos = _objective get "position";
            private _distance = _groupPos distance2D _targetPos;
            private _maxDistance = _objective getOrDefault ["maxDistance", 10000];
            private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
            private _urgency = _decision getOrDefault ["urgency", 0];

            if (
                _side isEqualTo _objectiveSide &&
                { _assigned < _maxGroups } &&
                { _distance <= _maxDistance }
            ) then {
                private _priority = _objective getOrDefault ["priority", 50];
                private _score = _priority + (_urgency * 0.5) - (_distance / 1000);
                if (_score > _bestScore) then {
                    _bestScore = _score;
                    _bestObjective = _objective;
                };
            };
        } forEach _objectives;

        if (count _bestObjective > 0) then {
            private _objectiveId = _bestObjective get "id";
            _capacity set [_objectiveId, (_capacity getOrDefault [_objectiveId, 0]) + 1];

            private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
            _plan pushBack createHashMapFromArray [
                ["group", _group],
                ["objectiveId", _objectiveId],
                ["position", +(_bestObjective get "position")],
                ["score", _bestScore],
                ["posture", _decision getOrDefault ["posture", "HOLD"]]
            ];
        };
    };
} forEach (_snapshot getOrDefault ["groups", []]);

_plan
