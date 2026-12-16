/*
    Builds a threat/defense picture for every registered objective.

    Threat is a confidence-weighted hostile strength estimate with distance
    falloff. Friendly defense strength is counted from snapshot groups within
    1.5 km. This is a coarse planning estimate, not a combat power simulation.
*/
if (!isServer) exitWith { createHashMap };

params [
    ["_snapshot", createHashMap, [createHashMap]],
    ["_objectives", [], [[]]],
    ["_contacts", [], [[]]]
];

private _results = createHashMap;
private _groups = _snapshot getOrDefault ["groups", []];

{
    private _objective = _x;
    private _id = _objective get "id";
    private _side = _objective get "side";
    private _position = _objective get "position";

    private _friendlyGroups = 0;
    private _friendlyUnits = 0;
    private _threatScore = 0;
    private _nearbyContacts = [];

    {
        private _record = _x;
        private _group = _record get "group";
        if (
            (_record get "side") isEqualTo _side &&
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

        if (
            (_observerSide isEqualTo sideUnknown || {_observerSide isEqualTo _side}) &&
            !(_contactSide isEqualTo _side) &&
            {!(_contactSide isEqualTo civilian)} &&
            {!(_contactSide isEqualTo sideUnknown)}
        ) then {
            private _distance = (_contact get "position") distance2D _position;
            if (_distance <= 5000) then {
                private _confidence = _contact getOrDefault ["confidence", 0];
                private _strength = _contact getOrDefault ["strength", 0];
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
                private _errorMargin = _contact getOrDefault ["errorMargin", 0];
                private _positionConfidence = 1 - (((_errorMargin max 0) / 5000) min 0.8);
                private _distanceFactor = 1 - ((_distance / 5000) * 0.65);
                private _contribution = _strength * _confidence * _positionConfidence * _classWeight * _distanceFactor;
                _threatScore = _threatScore + _contribution;
                _nearbyContacts pushBack (_contact get "id");
            };
        };
    } forEach _contacts;

    private _defenseScore = _friendlyUnits;
    private _ratio = if (_threatScore > 0) then {
        _defenseScore / _threatScore
    } else {
        99
    };

    _results set [_id, createHashMapFromArray [
        ["objectiveId", _id],
        ["side", _side],
        ["friendlyGroups", _friendlyGroups],
        ["friendlyUnits", _friendlyUnits],
        ["threatScore", _threatScore],
        ["defenseScore", _defenseScore],
        ["forceRatio", _ratio],
        ["nearbyContacts", _nearbyContacts],
        ["assessedAt", diag_tickTime]
    ]];
} forEach _objectives;

_results
