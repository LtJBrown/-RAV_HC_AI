/*
    Dispatch eligible registered reserves against queued requests.
    Normal operations retain a configurable share of reserve formations.
    A critical local force collapse may commit the full reserve pool.
*/
if (!isServer) exitWith {0};
params [
    ["_snapshot", createHashMap, [createHashMap]],
    ["_objectives", [], [[]]],
    ["_decisions", createHashMap, [createHashMap]]
];

private _now = diag_tickTime;
private _requests = missionNamespace getVariable ["rav_reinforcement_requests", createHashMap];
private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _assessments = missionNamespace getVariable ["rav_objective_assessments", createHashMap];
private _retainPercent = ((missionNamespace getVariable ["rav_commander_reserve_percent", 25]) max 0) min 80;
private _minimumReserves = (missionNamespace getVariable ["rav_commander_minimum_reserves", 0]) max 0;
private _dispatched = 0;
private _orderedRequests = [];
{
    private _request = _requests get _x;
    _orderedRequests pushBack [-(_request getOrDefault ["priority", 0]), _x];
} forEach (keys _requests);
_orderedRequests sort true;

{
    private _requestId = _x select 1;
    private _request = _requests get _requestId;

    if ((_request getOrDefault ["expiresAt", 0]) <= _now) then {
        _request set ["status", "EXPIRED"];
        _requests set [_requestId, _request];
    } else {
        private _objectiveId = _request get "objectiveId";
        private _side = _request get "side";
        private _objectiveIndex = _objectives findIf {
            (_x getOrDefault ["id", ""]) isEqualTo _objectiveId &&
            {(_x getOrDefault ["side", sideUnknown]) isEqualTo _side} &&
            {(_x getOrDefault ["status", "active"]) isEqualTo "active"}
        };

        if (_objectiveIndex < 0) then {
            _request set ["status", "INVALID_OBJECTIVE"];
            _requests set [_requestId, _request];
        } else {
            private _objective = _objectives select _objectiveIndex;
            private _targetPos = _objective get "position";
            private _role = _request get "role";
            private _needed = (_request getOrDefault ["groupsRequested", 1]) - (_request getOrDefault ["groupsDispatched", 0]);
            private _assessment = _assessments getOrDefault [_objectiveId, createHashMap];
            private _forceRatio = _assessment getOrDefault ["forceRatio", 99];
            private _totalSideReserves = {
                private _record = _reserves get _x;
                private _group = _record getOrDefault ["group", grpNull];
                (_record getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                {!isNull _group} && {side _group isEqualTo _side} &&
                {{alive _x} count units _group > 0} &&
                {{isPlayer _x} count units _group isEqualTo 0}
            } count (keys _reserves);
            private _reserveFloor = floor (_totalSideReserves * (_retainPercent / 100));
            _reserveFloor = (_reserveFloor max (floor _minimumReserves)) min _totalSideReserves;
            // Critical collapse overrides normal reserve-retention policy.
            if (_forceRatio < 0.35) then {_reserveFloor = 0;};

            while {_needed > 0} do {
                private _availableCount = {
                    private _record = _reserves get _x;
                    private _group = _record getOrDefault ["group", grpNull];
                    (_record getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                    {(_record getOrDefault ["status", "AVAILABLE"]) isEqualTo "AVAILABLE"} &&
                    {!isNull _group} && {local _group} && {side _group isEqualTo _side} &&
                    {{alive _x} count units _group > 0} &&
                    {{isPlayer _x} count units _group isEqualTo 0}
                } count (keys _reserves);
                if (_availableCount <= _reserveFloor) exitWith {};

                private _bestId = "";
                private _bestRecord = createHashMap;
                private _bestScore = -1e10;
                {
                    private _reserveId = _x;
                    private _reserve = _reserves get _reserveId;
                    private _group = _reserve getOrDefault ["group", grpNull];
                    private _reserveRole = _reserve getOrDefault ["role", "GENERAL"];
                    private _roleMatch = (_role isEqualTo "GENERAL") || {_reserveRole isEqualTo _role} || {_reserveRole isEqualTo "GENERAL"};
                    if (
                        (_reserve getOrDefault ["status", "AVAILABLE"]) isEqualTo "AVAILABLE" &&
                        {(_reserve getOrDefault ["side", sideUnknown]) isEqualTo _side} &&
                        {_roleMatch} && {!isNull _group} && {local _group} &&
                        {side _group isEqualTo _side} &&
                        {{alive _x} count units _group > 0} &&
                        {{isPlayer _x} count units _group isEqualTo 0}
                    ) then {
                        private _distance = (getPosATL (leader _group)) distance2D _targetPos;
                        private _score = (_reserve getOrDefault ["priority", 50]) - (_distance / 1000);
                        if (_score > _bestScore) then {
                            _bestScore = _score;
                            _bestId = _reserveId;
                            _bestRecord = _reserve;
                        };
                    };
                } forEach (keys _reserves);
                if (_bestId isEqualTo "") exitWith {};

                private _group = _bestRecord get "group";
                private _wp = _group addWaypoint [_targetPos, 0];
                _wp setWaypointType "MOVE";
                _wp setWaypointCompletionRadius 100;
                _wp setWaypointBehaviour "AWARE";
                _wp setWaypointCombatMode "YELLOW";
                _wp setWaypointSpeed "NORMAL";
                _group setCurrentWaypoint _wp;
                _group setVariable ["rav_reinforcement_waypoint", _wp select 1, true];
                _group setVariable ["rav_reserve_status", "DEPLOYED", true];
                _bestRecord set ["status", "DEPLOYED"];
                _bestRecord set ["requestId", _requestId];
                _bestRecord set ["objectiveId", _objectiveId];
                _bestRecord set ["deployedAt", _now];
                _reserves set [_bestId, _bestRecord];
                _request set ["groupsDispatched", (_request getOrDefault ["groupsDispatched", 0]) + 1];
                _request set ["updatedAt", _now];
                _needed = _needed - 1;
                _dispatched = _dispatched + 1;
            };

            if ((_request getOrDefault ["groupsDispatched", 0]) >= (_request getOrDefault ["groupsRequested", 1])) then {
                _request set ["status", "FULFILLED"];
            } else {
                _request set ["status", "PARTIAL"];
            };
            _requests set [_requestId, _request];
        };
    };
} forEach (keys _requests);

missionNamespace setVariable ["rav_reinforcement_requests", _requests];
missionNamespace setVariable ["rav_reinforcement_reserves", _reserves];
_dispatched
