/*
    Converts objective assessments into conservative, actionable postures.

    DEFEND: serious local force deficit; hold a dispersed defensive ring.
    REINFORCE: threat is competitive; concentrate friendly groups at the AO.
    ATTACK: clear friendly superiority and a sufficiently confident enemy track.
    HOLD: no attackable contact or no immediate force imbalance; preserve position.

    This function produces decisions only. Orders are issued by the planning
    and assignment lifecycle functions.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_objectives", [], [[]]],
    ["_assessments", createHashMap, [createHashMap]]
];

private _decisions = createHashMap;
{
    private _objective = _x;
    private _id = _objective getOrDefault ["id", ""];
    private _assessment = _assessments getOrDefault [_id, createHashMap];
    private _threat = _assessment getOrDefault ["threatScore", 0];
    private _defense = _assessment getOrDefault ["defenseScore", 0];
    private _ratio = _assessment getOrDefault ["forceRatio", 99];
    private _priority = _objective getOrDefault ["priority", 50];
    private _attackTarget = _assessment getOrDefault ["attackTargetPosition", []];
    private _targetConfidence = _assessment getOrDefault ["attackTargetConfidence", 0];
    private _posture = "HOLD";
    private _urgency = 0;
    private _reason = "No reliable hostile track requires a change in posture.";

    if (_threat >= 0.75) then {
        if (_ratio < 0.75) then {
            _posture = "DEFEND";
            _urgency = (85 + ((0.75 - _ratio) * 20)) min 100;
            _reason = "Estimated hostile strength substantially exceeds local friendly defense.";
        } else {
            if (_ratio < 1.35) then {
                _posture = "REINFORCE";
                _urgency = (60 + ((1.35 - _ratio) * 20)) min 84;
                _reason = "Local force balance is close; reinforce before committing to an attack.";
            } else {
                if (count _attackTarget >= 2 && {_targetConfidence >= 0.3}) then {
                    _posture = "ATTACK";
                    _urgency = (40 + ((_ratio - 1.35) * 8) + (_targetConfidence * 15)) min 80;
                    _reason = "Friendly force estimate has a meaningful advantage and a usable hostile track is available.";
                } else {
                    _posture = "HOLD";
                    _urgency = 15;
                    _reason = "Friendly force estimate is favorable, but no sufficiently reliable attack position is available.";
                };
            };
        };
    } else {
        if (_priority >= 80 && {_defense < 4}) then {
            _posture = "HOLD";
            _urgency = 10;
            _reason = "High-value objective has a light garrison; maintain the current position without advancing on unconfirmed threats.";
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
        ["forceRatio", _ratio],
        ["attackTargetPosition", +_attackTarget],
        ["attackTargetId", _assessment getOrDefault ["attackTargetId", ""]],
        ["attackTargetConfidence", _targetConfidence],
        ["decidedAt", diag_tickTime]
    ]];
} forEach _objectives;

_decisions
