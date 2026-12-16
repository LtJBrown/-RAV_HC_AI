/*
    Builds a confidence-weighted threat/defense picture for every objective.
    Also selects the strongest usable last-known hostile track as a possible
    attack target. RAV never reads the hostile entity's live position here.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_snapshot", createHashMap, [createHashMap]],
    ["_objectives", [], [[]]],
    ["_contacts", [], [[]]]
];

private _results = createHashMap;
private _groups = _snapshot getOrDefault ["groups", []];

{
    private _objective = _x;
    private _id = _objective getOrDefault ["id", ""];
    private _side = _objective getOrDefault ["side", sideUnknown];
    private _position = _objective getOrDefault ["position", []];
    if (_id isNotEqualTo "" && {count _position >= 2}) then {
        private _friendlyGroups = 0;
        private _friendlyUnits = 0;
        private _threatScore = 0;
        private _nearbyContacts = [];
        private _bestAttackScore = -1;
        private _attackTargetPosition = [];
        private _attackTargetId = "";
        private _attackTargetConfidence = 0;
        private _attackTargetCategory = "UNKNOWN";

        {
            private _record = _x;
            private _group = _record getOrDefault ["group", grpNull];
            if (
                (_record getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                {!isNull _group} &&
                {(getPosATL (leader _group)) distance2D _position <= 1500}
            ) then {
                _friendlyGroups = _friendlyGroups + 1;
                _friendlyUnits = _friendlyUnits + (_record getOrDefault ["unitCount", 0]);
            };
        } forEach _groups;

        {
            private _contact = _x;
            private _contactSide = _contact getOrDefault ["side", sideUnknown];
            private _observerSide = _contact getOrDefault ["observerSide", sideUnknown];
            private _contactPosition = _contact getOrDefault ["position", []];
            if (
                (_observerSide isEqualTo sideUnknown || {_observerSide isEqualTo _side}) &&
                {!(_contactSide isEqualTo _side)} &&
                {!(_contactSide in [civilian, sideUnknown])} &&
                {count _contactPosition >= 2}
            ) then {
                private _distance = _contactPosition distance2D _position;
                if (_distance <= 5000) then {
                    private _confidence = ((_contact getOrDefault ["confidence", 0]) max 0) min 1;
                    private _strength = (_contact getOrDefault ["strength", 0]) max 0;
                    private _category = _contact getOrDefault ["category", "UNKNOWN"];
                    private _classWeight = switch (_category) do {
                        case "ARMORED": {2.5};
                        case "AIR": {2.2};
                        case "GROUND_VEHICLE": {1.5};
                        case "STATIC_WEAPON": {1.4};
                        case "NAVAL": {1.4};
                        case "INFANTRY": {1.0};
                        case "MIXED": {1.6};
                        default {1.0};
                    };
                    private _errorMargin = (_contact getOrDefault ["errorMargin", 0]) max 0;
                    private _positionConfidence = 1 - (((_errorMargin / 5000) min 0.8) max 0);
                    private _distanceFactor = 1 - ((_distance / 5000) * 0.65);
                    private _contribution = _strength * _confidence * _positionConfidence * _classWeight * _distanceFactor;
                    _threatScore = _threatScore + _contribution;
                    _nearbyContacts pushBack (_contact getOrDefault ["id", ""]);

                    // Prefer tactically useful tracks: confidence and strength
                    // matter, but proximity to the objective also matters.
                    private _targetScore = _contribution;
                    if (_targetScore > _bestAttackScore && {_confidence >= 0.3}) then {
                        _bestAttackScore = _targetScore;
                        _attackTargetPosition = +_contactPosition;
                        _attackTargetId = _contact getOrDefault ["id", ""];
                        _attackTargetConfidence = _confidence;
                        _attackTargetCategory = _category;
                    };
                };
            };
        } forEach _contacts;

        private _defenseScore = _friendlyUnits;
        private _ratio = if (_threatScore > 0.01) then {_defenseScore / _threatScore} else {99};
        _results set [_id, createHashMapFromArray [
            ["objectiveId", _id],
            ["side", _side],
            ["friendlyGroups", _friendlyGroups],
            ["friendlyUnits", _friendlyUnits],
            ["threatScore", _threatScore],
            ["defenseScore", _defenseScore],
            ["forceRatio", _ratio],
            ["nearbyContacts", _nearbyContacts],
            ["attackTargetPosition", _attackTargetPosition],
            ["attackTargetId", _attackTargetId],
            ["attackTargetConfidence", _attackTargetConfidence],
            ["attackTargetCategory", _attackTargetCategory],
            ["attackTargetScore", _bestAttackScore],
            ["assessedAt", diag_tickTime]
        ]];
    };
} forEach _objectives;

_results
