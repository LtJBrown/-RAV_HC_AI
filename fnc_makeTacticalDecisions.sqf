/*
    Converts objective assessments into conservative commander postures.

    Postures are recommendations consumed by the planning layer:
      DEFEND      - meaningful hostile threat and weak local defense
      REINFORCE   - threat exceeds local defense but not critical
      ATTACK      - objective has no nearby threat and is under-strength
      HOLD        - no immediate force imbalance detected

    This function does not directly issue orders.
*/
if (!isServer) exitWith { createHashMap };

params [
    ["_objectives", [], [[]]],
    ["_assessments", createHashMap, [createHashMap]]
];

private _decisions = createHashMap;

{
    private _objective = _x;
    private _id = _objective get "id";
    private _assessment = _assessments getOrDefault [_id, createHashMap];

    private _threat = _assessment getOrDefault ["threatScore", 0];
    private _defense = _assessment getOrDefault ["defenseScore", 0];
    private _priority = _objective getOrDefault ["priority", 50];
    private _posture = "HOLD";
    private _urgency = 0;
    private _reason = "No significant local force imbalance.";

    if (_threat >= 1) then {
        if (_defense < (_threat * 0.75)) then {
            _posture = "DEFEND";
            _urgency = 90 min (40 + (_threat - _defense) * 3);
            _reason = "Nearby hostile strength exceeds estimated friendly defense.";
        } else {
            _posture = "REINFORCE";
            _urgency = 50 min (20 + (_threat * 0.5));
            _reason = "Hostile contacts are present; maintain or improve local strength.";
        };
    } else {
        if (_defense < 4 && {_priority >= 50}) then {
            _posture = "ATTACK";
            _urgency = 25;
            _reason = "No reported nearby threat and objective has a low friendly presence.";
        };
    };

    _decisions set [_id, createHashMapFromArray [
        ["objectiveId", _id],
        ["posture", _posture],
        ["urgency", _urgency],
        ["reason", _reason],
        ["priority", _priority],
        ["threatScore", _threat],
        ["defenseScore", _defense],
        ["forceRatio", _assessment getOrDefault ["forceRatio", 99]],
        ["decidedAt", diag_tickTime]
    ]];
} forEach _objectives;

_decisions
