/*
    Allocates and maintains registered combined-arms support assets.
    Assets are existing mission AI groups; this function does not spawn units,
    select live enemy positions, order direct fire, or issue artillery/air strikes.
    It taskes eligible assets to terrain/route-scored support positions and
    tracks QUEUED -> DEPLOYING -> ON_STATION / WAIT_LOCALITY / terminal states.

    [_contacts] call rav_fnc_processCombatSupport
    Returns counters for allocation, deployment, stationing, expiry and failure.
*/
if (!isServer) exitWith {createHashMap};
params [["_contacts", [], [[]]]];
private _now = diag_tickTime;
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _stats = createHashMapFromArray [
    ["allocated", 0], ["deploying", 0], ["onStation", 0], ["waitingLocality", 0],
    ["expired", 0], ["failed", 0], ["released", 0], ["waypointsIssued", 0],
    ["routeEvaluations", 0], ["retasked", 0], ["readinessRejected", 0]
];
private _terminalStatuses = ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"];
{
    private _requestId = _x;
    private _request = _requests get _requestId;
    if ((_request getOrDefault ["status", ""]) in _terminalStatuses && {_now - (_request getOrDefault ["terminalAt", _now]) > 3600}) then {
        _requests deleteAt _requestId;
    };
} forEach (keys _requests);

// Complete previously deferred release/unregister operations when locality returns.
{
    private _requestId = _x;
    private _request = _requests get _requestId;
    if ((_request getOrDefault ["status", ""]) isEqualTo "RELEASE_PENDING") then {
        private _assetId = _request getOrDefault ["assetId", ""];
        private _asset = _assets getOrDefault [_assetId, createHashMap];
        private _group = _asset getOrDefault ["group", grpNull];
        if (count _asset isEqualTo 0 || {isNull _group}) then {
            [_group, _request getOrDefault ["engagedOperator", objNull], _request getOrDefault ["engagedVehicle", objNull]] call rav_fnc_clearCombatSupportEngagement;
            {
                _request deleteAt _x;
            } forEach ["engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator", "engagedVehicle"];
            if (count _asset > 0) then {
                _asset set ["status", "LOST"];
                if (_asset getOrDefault ["unregisterPending", false]) then {
                    _assets deleteAt _assetId;
                } else {
                    _assets set [_assetId, _asset];
                };
            };
            _request set ["status", _request getOrDefault ["releaseTerminalStatus", "RELEASED"]];
            _request set ["assetId", ""];
            _request set ["releasedAt", _now];
            _request set ["terminalAt", _now];
            _requests set [_requestId, _request];
        } else {
            if (local _group) then {
                [_group, _request getOrDefault ["engagedOperator", objNull], _request getOrDefault ["engagedVehicle", objNull]] call rav_fnc_clearCombatSupportEngagement;
                {
                    _request deleteAt _x;
                } forEach ["engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator", "engagedVehicle"];
                [_group, true, _asset getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
                private _original = _asset getOrDefault ["originalPosture", []];
                if (count _original >= 4) then {
                    _group setBehaviourStrong (_original select 0);
                    _group setCombatMode (_original select 1);
                    _group setSpeedMode (_original select 2);
                    _group setFormation (_original select 3);
                };
                _group setVariable ["rav_combat_asset_status", "AVAILABLE", true];
                _group setVariable ["rav_combat_asset_request", nil, true];
                private _vehicles = _asset getOrDefault ["vehicles", []];
                private _vehicleAlive = !(_asset getOrDefault ["requiresVehicle", false]) || {{!isNull _x && {alive _x}} count _vehicles > 0};
                _asset set ["status", if ({{alive _x} count units _group > 0} && {_vehicleAlive}) then {"AVAILABLE"} else {"LOST"}];
                _asset set ["requestId", ""];
                _asset set ["lastTaskPosition", []];
                _asset set ["lastTargetId", ""];
                if (_asset getOrDefault ["unregisterPending", false]) then {
                    _group setVariable ["rav_is_combat_asset", nil, true];
                    _group setVariable ["rav_combat_asset_id", nil, true];
                    _group setVariable ["rav_combat_asset_status", nil, true];
                    _assets deleteAt _assetId;
                } else {
                    _assets set [_assetId, _asset];
                };
                _request set ["status", _request getOrDefault ["releaseTerminalStatus", "RELEASED"]];
                _request set ["assetId", ""];
                _request set ["releasedAt", _now];
                _requests set [_requestId, _request];
                _stats set ["released", (_stats get "released") + 1];
            };
        };
    };
} forEach (keys _requests);

// Sort queued requests by priority and age before allocating assets.
private _queue = [];
{
    private _request = _requests get _x;
    if ((_request getOrDefault ["status", ""]) isEqualTo "QUEUED") then {
        _queue pushBack [-(_request getOrDefault ["priority", 0]), _request getOrDefault ["createdAt", _now], _x];
    };
} forEach (keys _requests);
_queue sort true;
{
    private _requestId = _x select 2;
    private _request = _requests get _requestId;
    if ((_request getOrDefault ["expiresAt", 0]) <= _now) then {
        _request set ["status", "EXPIRED"];
        _request set ["updatedAt", _now];
        _request set ["terminalAt", _now];
        _requests set [_requestId, _request];
        _stats set ["expired", (_stats get "expired") + 1];
    } else {
        private _role = _request getOrDefault ["role", "GENERAL"];
        private _side = _request getOrDefault ["side", sideUnknown];
        private _objectiveId = _request getOrDefault ["objectiveId", ""];
        private _bestId = "";
        private _bestAsset = createHashMap;
        private _bestScore = -1e10;
        {
            private _candidateId = _x;
            private _candidate = _assets get _candidateId;
            private _candidateGroup = _candidate getOrDefault ["group", grpNull];
            private _candidateRole = _candidate getOrDefault ["role", "GENERAL"];
            private _rolePenalty = if (_candidateRole isEqualTo _role) then {0} else {
                if (_candidateRole isEqualTo "GENERAL") then {
                    if (count (_candidate getOrDefault ["vehicles", []]) > 0) then {12} else {1e6}
                } else {
                    if (_role isEqualTo "ARMOR" && {_candidateRole isEqualTo "MECHANIZED"}) then {8} else {
                        if (_role isEqualTo "ANTI_ARMOR" && {_candidateRole isEqualTo "ARMOR"}) then {8} else {1e6}
                    }
                }
            };
            if (
                (_candidate getOrDefault ["status", "UNKNOWN"]) isEqualTo "AVAILABLE" &&
                {(_candidate getOrDefault ["side", sideUnknown]) isEqualTo _side} &&
                {_rolePenalty < 1000} &&
                {!isNull _candidateGroup} && {local _candidateGroup} &&
                {{alive _x} count units _candidateGroup > 0} &&
                {{isPlayer _x} count units _candidateGroup isEqualTo 0}
            ) then {
                private _readiness = [_candidate] call rav_fnc_assessCombatAssetReadiness;
                _candidate set ["lastReadiness", _readiness];
                if (_readiness getOrDefault ["canDeploy", false]) then {
                    private _distance = (getPosATL (leader _candidateGroup)) distance2D (_request get "targetPosition");
                    private _maxRange = _candidate getOrDefault ["engagementRange", 1800];
                    if (_distance <= _maxRange) then {
                        private _readinessBonus = if (_readiness getOrDefault ["canEngage", false]) then {8} else {0};
                        private _score = (_candidate getOrDefault ["priority", 50]) + (_request getOrDefault ["priority", 50]) + _readinessBonus - (_distance / 1000) - _rolePenalty;
                        if (_score > _bestScore) then {_bestScore = _score; _bestId = _candidateId; _bestAsset = _candidate};
                    };
                } else {
                    _stats set ["readinessRejected", (_stats get "readinessRejected") + 1];
                };
                _assets set [_candidateId, _candidate];
            };
        } forEach (keys _assets);
        if (_bestId isNotEqualTo "") then {
            private _group = _bestAsset get "group";
            _bestAsset set ["status", "ASSIGNED"];
            _bestAsset set ["requestId", _requestId];
            _bestAsset set ["assignedAt", _now];
            _assets set [_bestId, _bestAsset];
            _request set ["assetId", _bestId];
            _request set ["status", "DEPLOYING"];
            _request set ["assignedAt", _now];
            _request set ["updatedAt", _now];
            _group setVariable ["rav_combat_asset_status", "ASSIGNED", true];
            _group setVariable ["rav_combat_asset_request", _requestId, true];
            _requests set [_requestId, _request];
            _stats set ["allocated", (_stats get "allocated") + 1];
        };
    };
} forEach _queue;

// Maintain active requests and issue/recover the RAV-owned support task.
{
    private _requestId = _x;
    private _request = _requests get _requestId;
    private _status = _request getOrDefault ["status", "UNKNOWN"];
    if (_status in ["DEPLOYING", "ON_STATION", "WAIT_LOCALITY"]) then {
        if ((_request getOrDefault ["expiresAt", 0]) <= _now) then {
            [_requestId, "Support request TTL expired", "EXPIRED"] call rav_fnc_releaseCombatSupport;
            _requests = missionNamespace getVariable ["rav_combat_support_requests", _requests];
            _assets = missionNamespace getVariable ["rav_combat_assets", _assets];
            _stats set ["expired", (_stats get "expired") + 1];
        } else {
            private _objectiveId = _request getOrDefault ["objectiveId", ""];
            private _objectiveIndex = _objectives findIf {(_x getOrDefault ["id", ""]) isEqualTo _objectiveId && {(_x getOrDefault ["status", "active"]) isEqualTo "active"}};
            private _objectiveSideValid = _objectiveIndex >= 0 && {((_objectives select _objectiveIndex) getOrDefault ["side", sideUnknown]) isEqualTo (_request getOrDefault ["side", sideUnknown])};
            if (!_objectiveSideValid) then {
                [_requestId, "Objective removed, inactive, or changed side", "CANCELLED"] call rav_fnc_releaseCombatSupport;
                _requests = missionNamespace getVariable ["rav_combat_support_requests", _requests];
                _assets = missionNamespace getVariable ["rav_combat_assets", _assets];
            } else {
                private _assetId = _request getOrDefault ["assetId", ""];
                private _asset = _assets getOrDefault [_assetId, createHashMap];
                private _group = _asset getOrDefault ["group", grpNull];
                if (count _asset isEqualTo 0 || {isNull _group} || {{alive _x} count units _group isEqualTo 0}) then {
                    _request set ["status", "FAILED"];
                    _request set ["failureReason", "Registered support group is unavailable"];
                    _request set ["updatedAt", _now];
                    _request set ["terminalAt", _now];
                    _requests set [_requestId, _request];
                    if (count _asset > 0) then {
                        _asset set ["status", "LOST"];
                        _asset set ["requestId", ""];
                        if (!isNull _group) then {
                            _group setVariable ["rav_combat_asset_status", "LOST", true];
                            _group setVariable ["rav_combat_asset_request", nil, true];
                        };
                        _assets set [_assetId, _asset];
                    };
                    _stats set ["failed", (_stats get "failed") + 1];
                } else {
                    private _vehicles = _asset getOrDefault ["vehicles", []];
                    private _vehicleAlive = !(_asset getOrDefault ["requiresVehicle", false]) || {{!isNull _x && {alive _x}} count _vehicles > 0};
                    if (!_vehicleAlive) then {
                        [_requestId, "Required combat vehicle was destroyed", "FAILED"] call rav_fnc_releaseCombatSupport;
                        _requests = missionNamespace getVariable ["rav_combat_support_requests", _requests];
                        _assets = missionNamespace getVariable ["rav_combat_assets", _assets];
                        _stats set ["failed", (_stats get "failed") + 1];
                    } else {
                        if (!local _group) then {
                            _request set ["status", "WAIT_LOCALITY"];
                            _request set ["updatedAt", _now];
                            _group setVariable ["rav_combat_asset_status", "WAIT_LOCALITY", true];
                            _requests set [_requestId, _request];
                            _asset set ["status", "WAIT_LOCALITY"];
                            _assets set [_assetId, _asset];
                            _stats set ["waitingLocality", (_stats get "waitingLocality") + 1];
                        } else {
                            private _objective = _objectives select _objectiveIndex;
                            private _target = _request getOrDefault ["targetPosition", _objective get "position"];
                            private _oldTaskPosition = _request getOrDefault ["taskPosition", []];
                            private _oldReferenceTarget = _request getOrDefault ["lastReferenceTargetPosition", []];
                            private _targetMoved = count _oldReferenceTarget < 2 || {(_oldReferenceTarget distance2D _target) > 200};
                            private _leader = leader _group;
                            private _leaderDistance = if (isNull _leader || {count _oldTaskPosition < 2}) then {1e10} else {(getPosATL _leader) distance2D _oldTaskPosition};
                            private _stationDeviation = _status isEqualTo "ON_STATION" && {_leaderDistance > 125};
                            if (_stationDeviation) then {_request set ["repositionNeeded", true]};
                            private _needsIssue = _status isEqualTo "WAIT_LOCALITY" || {_status isEqualTo "DEPLOYING" && {count _oldTaskPosition < 2}} || {_targetMoved} || {_request getOrDefault ["repositionNeeded", false]};
                            if (_needsIssue && {(behaviour (leader _group)) isNotEqualTo "COMBAT"}) then {
                                private _selection = [_assetId, _objective get "position", _target, _request getOrDefault ["role", "GENERAL"], _request getOrDefault ["side", sideUnknown], _group, _contacts] call rav_fnc_getCombatSupportPosition;
                                if ((_selection getOrDefault ["reason", ""]) isEqualTo "TERRAIN_AND_ROUTE_SCORED") then {_stats set ["routeEvaluations", (_stats get "routeEvaluations") + 1]};
                                private _taskPosition = _selection getOrDefault ["position", []];
                                if (count _taskPosition >= 2) then {
                                    private _waypointIndex = [_group, _taskPosition, _request getOrDefault ["role", "GENERAL"]] call rav_fnc_issueCombatSupportWaypoint;
                                    if (_waypointIndex >= 0) then {
                                        _request set ["taskPosition", +_taskPosition];
                                        _request set ["lastReferenceTargetPosition", +_target];
                                        _request set ["repositionNeeded", false];
                                        _request set ["routeRisk", _selection getOrDefault ["routeScore", 0]];
                                        _request set ["positionReason", _selection getOrDefault ["reason", ""]];
                                        _request set ["waypointIndex", _waypointIndex];
                                        _request set ["lastTaskIssuedAt", _now];
                                        _request set ["status", "DEPLOYING"];
                                        _group setBehaviourStrong "AWARE";
                                        _group setCombatMode "YELLOW";
                                        _group setSpeedMode "NORMAL";
                                        _group setFormation "WEDGE";
                                        _group setVariable ["rav_combat_asset_status", "DEPLOYING", true];
                                        _asset set ["status", "ASSIGNED"];
                                        _asset set ["lastTaskPosition", +_taskPosition];
                                        _asset set ["lastTargetId", _request getOrDefault ["targetContactId", ""]];
                                        _assets set [_assetId, _asset];
                                        _stats set ["waypointsIssued", (_stats get "waypointsIssued") + 1];
                                        if (count _oldTaskPosition >= 2) then {_stats set ["retasked", (_stats get "retasked") + 1]};
                                    };
                                };
                            };
                            private _taskPosition = _request getOrDefault ["taskPosition", []];
                            if (count _taskPosition >= 2 && {(getPosATL (leader _group)) distance2D _taskPosition <= 125}) then {
                                _request set ["status", "ON_STATION"];
                                _request set ["onStationAt", _request getOrDefault ["onStationAt", _now]];
                                _group setVariable ["rav_combat_asset_status", "ON_STATION", true];
                                _asset set ["status", "ON_STATION"];
                                _assets set [_assetId, _asset];
                            } else {
                                if ((_request getOrDefault ["status", ""]) isEqualTo "ON_STATION") then {
                                    _request set ["status", "DEPLOYING"];
                                    _group setVariable ["rav_combat_asset_status", "DEPLOYING", true];
                                    _asset set ["status", "ASSIGNED"];
                                    _assets set [_assetId, _asset];
                                };
                            };
                            _requests set [_requestId, _request];
                            if ((_request getOrDefault ["status", ""]) isEqualTo "ON_STATION") then {_stats set ["onStation", (_stats get "onStation") + 1]} else {_stats set ["deploying", (_stats get "deploying") + 1]};
                        };
                    };
                };
            };
        };
    };
} forEach (keys _requests);

missionNamespace setVariable ["rav_combat_assets", _assets];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
_stats
