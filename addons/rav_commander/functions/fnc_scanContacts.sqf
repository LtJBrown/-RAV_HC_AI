/*
    Collects hostile contacts from Arma's existing AI target knowledge.

    Important design constraints:
    - Runs on the server and queries only server-local friendly AI groups.
    - Excludes player-containing groups as sensor sources in this milestone.
    - Uses targetsQuery/targetKnowledge last-known positions, never getPosATL
      on the hostile target, so RAV does not grant omniscient live coordinates.
    - Contacts are scoped to the observing side and expire if not refreshed.
    - Strength is the number of distinct hostile entities actually observed,
      not the enemy group's true roster size.

    Called by rav_fnc_runCommander with the current group snapshot.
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

                    if (
                        (_knownByGroup || _knownByUnit) &&
                        {_knownSide isEqualTo _targetSide}
                    ) then {
                        if (count _knownPosition < 2) then {
                            _knownPosition = _queryPosition;
                        };

                        if (count _knownPosition >= 2) then {
                            private _targetGroup = group _target;
                            private _targetGroupKey = if (isNull _targetGroup) then {
                                netId _target
                            } else {
                                private _targetLeader = leader _targetGroup;
                                if (isNull _targetLeader) then {netId _target} else {netId _targetLeader}
                            };
                            if (_targetGroupKey isEqualTo "") then {
                                _targetGroupKey = str _target;
                            };

                            private _contactId = format ["AUTO_%1_%2", str _observerSide, _targetGroupKey];
                            private _entry = _detections getOrDefault [
                                _contactId,
                                createHashMapFromArray [
                                    ["side", _targetSide],
                                    ["observerSide", _observerSide],
                                    ["entities", []],
                                    ["sumX", 0],
                                    ["sumY", 0],
                                    ["sumZ", 0],
                                    ["positionCount", 0],
                                    ["confidence", 0]
                                ]
                            ];

                            private _entities = _entry get "entities";
                            if !(_target in _entities) then {
                                _entities pushBack _target;
                                _entry set ["entities", _entities];
                                _entry set ["sumX", (_entry get "sumX") + (_knownPosition select 0)];
                                _entry set ["sumY", (_entry get "sumY") + (_knownPosition select 1)];
                                _entry set ["sumZ", (_entry get "sumZ") + (if (count _knownPosition > 2) then {_knownPosition select 2} else {0})];
                                _entry set ["positionCount", (_entry get "positionCount") + 1];
                            };

                            private _ageConfidence = 1 - ((_targetAge / _maxTargetAge) min 1);
                            private _uncertainty = (_errorMargin max 0) min 1500;
                            private _errorConfidence = 1 - (_uncertainty / 1875);
                            private _confidence = ((_ageConfidence * _errorConfidence) max 0.1) min 0.95;
                            _entry set ["confidence", (_entry get "confidence") max _confidence];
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
    private _positionCount = _entry get "positionCount";

    if (_positionCount > 0) then {
        private _position = [
            (_entry get "sumX") / _positionCount,
            (_entry get "sumY") / _positionCount,
            (_entry get "sumZ") / _positionCount
        ];
        private _strength = count (_entry get "entities");

        if ([
            _contactId,
            _entry get "side",
            _position,
            _strength,
            _entry get "confidence",
            "AI_SENSOR",
            _contactTTL,
            _entry get "observerSide"
        ] call rav_fnc_reportContact) then {
            _reported = _reported + 1;
        };
    };
} forEach (keys _detections);

_reported
