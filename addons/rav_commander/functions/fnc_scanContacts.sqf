/*
    Collects hostile contacts from Arma's existing AI target knowledge.
    Uses last-known positions and targetKnowledge error margins; it never
    reads the hostile entity's current position for intelligence reporting.
*/
if (!isServer) exitWith { 0 };
params [["_snapshot", createHashMap, [createHashMap]]];

private _maxTargetAge = 20;
private _contactTTL = 45;
private _detections = createHashMap;

{
    private _groupRecord = _x;
    private _observerGroup = _groupRecord getOrDefault ["group", grpNull];
    private _observer = _groupRecord getOrDefault ["leader", objNull];
    private _observerSide = _groupRecord getOrDefault ["side", sideUnknown];

    if (
        !isNull _observerGroup &&
        {local _observerGroup} &&
        {!isNull _observer} &&
        {alive _observer} &&
        {_observerSide in [west, east, resistance]} &&
        {{isPlayer _x} count units _observerGroup isEqualTo 0}
    ) then {
        private _knownTargets = _observer targetsQuery [objNull, sideUnknown, "", [], _maxTargetAge];
        private _observerId = netId _observer;
        if (_observerId isEqualTo "") then {_observerId = str _observer};

        {
            _x params [
                ["_accuracy", 0, [0]],
                ["_target", objNull, [objNull]],
                ["_targetSide", sideUnknown, [west]],
                ["_targetType", "", [""]],
                ["_queryPosition", [], [[]]],
                ["_targetAge", 999, [0]]
            ];

            if (
                !isNull _target &&
                {alive _target} &&
                {_targetSide in [west, east, resistance]} &&
                {!(_targetSide isEqualTo _observerSide)} &&
                {_targetAge <= _maxTargetAge}
            ) then {
                private _knowledge = _observer targetKnowledge _target;
                if (count _knowledge >= 7) then {
                    _knowledge params [
                        "_knownByGroup",
                        "_knownByUnit",
                        "_lastSeen",
                        "_lastThreat",
                        "_knownSide",
                        "_errorMargin",
                        "_knownPosition"
                    ];

                    if ((_knownByGroup || _knownByUnit) && {_knownSide isEqualTo _targetSide}) then {
                        if (count _knownPosition < 2) then {_knownPosition = _queryPosition};
                        if (count _knownPosition >= 2) then {
                            private _targetGroup = group _target;
                            private _targetGroupKey = if (isNull _targetGroup) then {
                                netId _target
                            } else {
                                private _targetLeader = leader _targetGroup;
                                if (isNull _targetLeader) then {netId _target} else {netId _targetLeader}
                            };
                            if (_targetGroupKey isEqualTo "") then {_targetGroupKey = str _target};

                            private _contactId = format ["AUTO_%1_%2", str _observerSide, _targetGroupKey];
                            private _entry = _detections getOrDefault [
                                _contactId,
                                createHashMapFromArray [
                                    ["side", _targetSide],
                                    ["observerSide", _observerSide],
                                    ["entities", []],
                                    ["observationKeys", []],
                                    ["observations", []],
                                    ["categories", []],
                                    ["types", []],
                                    ["confidence", 0]
                                ]
                            ];

                            private _entities = _entry get "entities";
                            _entities pushBackUnique _target;
                            _entry set ["entities", _entities];

                            private _targetId = netId _target;
                            if (_targetId isEqualTo "") then {_targetId = str _target};
                            private _observationKey = format ["%1|%2", _observerId, _targetId];
                            private _observationKeys = _entry get "observationKeys";
                            if !(_observationKey in _observationKeys) then {
                                _observationKeys pushBack _observationKey;
                                _entry set ["observationKeys", _observationKeys];

                                private _ageConfidence = 1 - ((_targetAge / _maxTargetAge) min 1);
                                private _uncertainty = (_errorMargin max 0) min 5000;
                                private _errorConfidence = 1 - (_uncertainty / 6250);
                                private _confidence = ((_ageConfidence * _errorConfidence * (_accuracy max 0.1)) max 0.05) min 0.95;
                                private _observations = _entry get "observations";
                                _observations pushBack [+_knownPosition, _errorMargin, _confidence, _observerId];
                                _entry set ["observations", _observations];
                                _entry set ["confidence", (_entry get "confidence") max _confidence];
                            };

                            private _categories = _entry get "categories";
                            _categories pushBackUnique ([_target] call rav_fnc_classifyContact);
                            _entry set ["categories", _categories];
                            private _types = _entry get "types";
                            if !(_targetType isEqualTo "") then {_types pushBackUnique _targetType};
                            _entry set ["types", _types];
                            _detections set [_contactId, _entry];
                        };
                    };
                };
            };
        } forEach _knownTargets;
    };
} forEach (_snapshot getOrDefault ["groups", []]);

private _reported = 0;
{
    private _contactId = _x;
    private _entry = _detections get _contactId;
    private _fused = [_entry get "observations"] call rav_fnc_fuseContacts;

    if (count _fused > 0) then {
        private _categories = _entry get "categories";
        private _category = if (count _categories isEqualTo 1) then {_categories select 0} else {"MIXED"};
        private _strength = count (_entry get "entities");
        private _types = _entry get "types";

        if ([
            _contactId,
            _entry get "side",
            _fused get "position",
            _strength,
            _fused get "confidence",
            "AI_SENSOR",
            _contactTTL,
            _entry get "observerSide",
            _category,
            _fused get "sourceCount",
            _fused get "errorMargin",
            _types
        ] call rav_fnc_reportContact) then {
            _reported = _reported + 1;
        };
    };
} forEach (keys _detections);

_reported
