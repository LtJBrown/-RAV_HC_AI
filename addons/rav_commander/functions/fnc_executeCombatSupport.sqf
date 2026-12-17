/*
    Executes bounded direct-fire support orders for ON_STATION registered assets.

    A target must come from a fresh AI_SENSOR contact and pass live validation
    for the selected target-specific local turret: hostility, role/category,
    operator knowledge, range, and current VIEW visibility. Target ranking uses
    threat value, confidence/strength, visibility, knowledge, range, and
    proximity to the supported objective. Role-specific ammo reserves prevent
    routine engagements from consuming the final configured rounds; emergency
    targets near the objective may override that reserve.

    [_contacts] call rav_fnc_executeCombatSupport
*/
if (!isServer) exitWith {createHashMap};
params [["_contacts", [], [[]]]];
private _now = diag_tickTime;
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _stats = createHashMapFromArray [
    ["requestsChecked", 0], ["assetsReady", 0], ["engagementOrders", 0],
    ["waitingForSensorEntity", 0], ["notKnownByOperator", 0],
    ["noLineOfSight", 0], ["outOfRange", 0], ["noAmmo", 0],
    ["noOperator", 0], ["invalidTarget", 0], ["cooldownSkipped", 0],
    ["targetSwitches", 0], ["staleEngagementsCleared", 0],
    ["notOnStationCleared", 0], ["disabledByMission", 0], ["orderBudgetSkipped", 0],
    ["turretSelections", 0], ["rolePriorityRejected", 0],
    ["targetScoresEvaluated", 0], ["ammoReserveHolds", 0],
    ["emergencyReserveOverrides", 0]
];
private _liveFireEnabled = missionNamespace getVariable ["rav_combat_support_live_fire", true];
private _maxOrdersPerCycle = 3;
private _ordersIssued = 0;
private _reserveDefaults = createHashMapFromArray [
    ["ANTI_AIR", 2], ["ANTI_ARMOR", 2], ["ARMOR", 5], ["MECHANIZED", 8], ["GENERAL", 1]
];
private _ammoReserveMap = missionNamespace getVariable ["rav_combat_ammo_reserve_rounds", _reserveDefaults];
if !(_ammoReserveMap isEqualType createHashMap) then {_ammoReserveMap = _reserveDefaults};

private _clearEngagement = {
    params ["_request", "_group", ["_fallbackOperator", objNull], ["_fallbackVehicle", objNull]];
    private _operator = _request getOrDefault ["engagedOperator", _fallbackOperator];
    private _vehicle = _request getOrDefault ["engagedVehicle", _fallbackVehicle];
    [_group, _operator, _vehicle] call rav_fnc_clearCombatSupportEngagement;
    _request set ["engagedTargetId", ""];
    {
        _request deleteAt _x;
    } forEach ["engagedTarget", "engagedTargetCategory", "engagedOperator", "engagedVehicle", "engagedTurretPath"];
    _request set ["lastEngagementOrderAt", 0];
};

{
    private _requestId = _x;
    private _request = _requests get _requestId;
    private _status = _request getOrDefault ["status", ""];
    private _assetId = _request getOrDefault ["assetId", ""];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _group = _asset getOrDefault ["group", grpNull];
    private _previousTargetId = _request getOrDefault ["engagedTargetId", ""];
    private _hasEngagementReference = _previousTargetId isNotEqualTo "" || {
        (_request getOrDefault ["engagementStatus", ""]) isEqualTo "ENGAGING"
    } || {!isNull (_request getOrDefault ["engagedTarget", objNull])} || {
        !isNull (_request getOrDefault ["engagedOperator", objNull])
    } || {!isNull (_request getOrDefault ["engagedVehicle", objNull])};

    if (_status isNotEqualTo "ON_STATION") then {
        if (_hasEngagementReference) then {
            [_request, _group] call _clearEngagement;
            _request set ["engagementStatus", "ASSET_NOT_ON_STATION"];
            _stats set ["notOnStationCleared", (_stats get "notOnStationCleared") + 1];
        };
    } else {
        _stats set ["requestsChecked", (_stats get "requestsChecked") + 1];
        if (!_liveFireEnabled) then {
            [_request, _group] call _clearEngagement;
            _request set ["engagementStatus", "DISABLED_BY_MISSION"];
            _stats set ["disabledByMission", (_stats get "disabledByMission") + 1];
        } else {
            private _contactId = _request getOrDefault ["targetContactId", ""];
            private _contactIndex = _contacts findIf {
                (_x getOrDefault ["id", ""]) isEqualTo _contactId &&
                {(_x getOrDefault ["expiresAt", 0]) > _now} &&
                {(_x getOrDefault ["side", sideUnknown]) isNotEqualTo (_request getOrDefault ["side", sideUnknown])} &&
                {(_x getOrDefault ["observerSide", sideUnknown]) in [(_request getOrDefault ["side", sideUnknown]), sideUnknown]} &&
                {(_x getOrDefault ["confidence", 0]) >= 0.45} &&
                {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"}
            };

            if (count _asset isEqualTo 0 || {_contactIndex < 0}) then {
                [_request, _group] call _clearEngagement;
                _request set ["engagementStatus", if (count _asset isEqualTo 0) then {"ASSET_MISSING"} else {"WAITING_FOR_FRESH_CONTACT"}];
                _stats set ["waitingForSensorEntity", (_stats get "waitingForSensorEntity") + 1];
            } else {
                private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
                _request set ["lastReadiness", _readiness getOrDefault ["reason", "UNKNOWN"]];
                _asset set ["lastReadiness", _readiness];
                _assets set [_assetId, _asset];

                if !(_readiness getOrDefault ["canEngage", false]) then {
                    private _reason = _readiness getOrDefault ["reason", "NOT_READY"];
                    private _safeStatus = switch (_reason) do {
                        case "NO_ROLE_COMPATIBLE_TURRET": {"NO_AMMUNITION"};
                        case "NO_TURRET_WEAPON": {"NO_AMMUNITION"};
                        case "NO_LOCAL_OPERATIONAL_VEHICLE": {"NO_LOCAL_OPERATIONAL_CREWED_VEHICLE"};
                        case "NON_VEHICLE_ASSET_NO_DIRECT_FIRE_PLATFORM": {"INFANTRY_OR_GENERAL_ASSET_NO_VEHICLE_WEAPON_PLATFORM"};
                        default {_reason};
                    };
                    [_request, _readiness getOrDefault ["group", _group]] call _clearEngagement;
                    _request set ["engagementStatus", _safeStatus];
                    _request set ["engagementDetail", _reason];
                    if (_reason in ["NO_AMMUNITION", "NO_ROLE_COMPATIBLE_TURRET"]) then {
                        _stats set ["noAmmo", (_stats get "noAmmo") + 1];
                    };
                    if (_reason isEqualTo "NO_LOCAL_WEAPON_OPERATOR") then {
                        _stats set ["noOperator", (_stats get "noOperator") + 1];
                    };
                } else {
                    _stats set ["assetsReady", (_stats get "assetsReady") + 1];
                    private _contact = _contacts select _contactIndex;
                    private _entities = _contact getOrDefault ["knownEntities", []];
                    private _groupNow = _readiness get "group";
                    private _role = _request getOrDefault ["role", "GENERAL"];
                    private _side = _request getOrDefault ["side", sideUnknown];
                    private _roleCap = switch (_role) do {
                        case "ANTI_AIR": {6000};
                        case "ANTI_ARMOR": {3000};
                        case "ARMOR": {2500};
                        case "MECHANIZED": {1800};
                        default {1500};
                    };
                    private _maxRange = ((_asset getOrDefault ["engagementRange", 1800]) min _roleCap) max 250;
                    _request set ["effectiveEngagementRange", _maxRange];
                    private _platformProfile = _readiness getOrDefault ["platformProfile", createHashMap];
                    private _bestTarget = objNull;
                    private _bestTargetId = "";
                    private _bestCategory = "UNKNOWN";
                    private _bestOperator = objNull;
                    private _bestVehicle = objNull;
                    private _bestTurretPath = [];
                    private _bestTurretRounds = 0;
                    private _bestTargetPriority = createHashMap;
                    private _bestScore = -1e10;
                    private _reasons = createHashMap;

                    {
                        private _target = _x;
                        if (_target isEqualType objNull && {!isNull _target}) then {
                            private _category = [_target] call rav_fnc_classifyContact;
                            private _turretSelection = [_platformProfile, _role, _category] call rav_fnc_selectCombatTurret;
                            if (_turretSelection getOrDefault ["canEngage", false]) then {
                                _stats set ["turretSelections", (_stats get "turretSelections") + 1];
                                private _candidateOperator = _turretSelection get "operator";
                                private _candidateVehicle = _readiness get "vehicle";
                                private _assessment = [_target, _candidateOperator, _candidateVehicle, _role, _side, _maxRange] call rav_fnc_assessCombatSupportTarget;
                                private _reason = _assessment getOrDefault ["reason", "INVALID_TARGET"];
                                _reasons set [_reason, (_reasons getOrDefault [_reason, 0]) + 1];
                                if (_assessment getOrDefault ["valid", false]) then {
                                    private _priority = [_target, _assessment, _contact, _request, _role] call rav_fnc_scoreCombatSupportTarget;
                                    if (_priority getOrDefault ["valid", false]) then {
                                        _stats set ["targetScoresEvaluated", (_stats get "targetScoresEvaluated") + 1];
                                        private _targetId = netId _target;
                                        if (_targetId isEqualTo "") then {_targetId = str _target};
                                        private _score = _priority getOrDefault ["score", -1e10];
                                        if (_score > _bestScore) then {
                                            _bestScore = _score;
                                            _bestTarget = _target;
                                            _bestTargetId = _targetId;
                                            _bestCategory = _category;
                                            _bestOperator = _candidateOperator;
                                            _bestVehicle = _candidateVehicle;
                                            _bestTurretPath = +(_turretSelection getOrDefault ["turretPath", []]);
                                            _bestTurretRounds = _turretSelection getOrDefault ["reserveEligibleRounds", 0];
                                            _bestTargetPriority = _priority;
                                        };
                                    };
                                };
                            } else {
                                _stats set ["rolePriorityRejected", (_stats get "rolePriorityRejected") + 1];
                                _reasons set ["NO_COMPATIBLE_TURRET", (_reasons getOrDefault ["NO_COMPATIBLE_TURRET", 0]) + 1];
                            };
                        };
                    } forEach _entities;

                    // Revalidate the prior engagement against its own operator and vehicle.
                    private _lastTarget = _request getOrDefault ["engagedTarget", objNull];
                    private _lastOperator = _request getOrDefault ["engagedOperator", objNull];
                    private _lastVehicle = _request getOrDefault ["engagedVehicle", objNull];
                    private _previousStillValid = false;
                    if (_previousTargetId isEqualTo "" && {_hasEngagementReference}) then {
                        [_request, _groupNow, _lastOperator, _lastVehicle] call _clearEngagement;
                        _stats set ["staleEngagementsCleared", (_stats get "staleEngagementsCleared") + 1];
                        _hasEngagementReference = false;
                    };
                    if (_previousTargetId isNotEqualTo "") then {
                        if (!isNull _lastTarget && {!isNull _lastOperator} && {!isNull _lastVehicle}) then {
                            private _lastAssessment = [_lastTarget, _lastOperator, _lastVehicle, _role, _side, _maxRange] call rav_fnc_assessCombatSupportTarget;
                            private _lastObjectId = netId _lastTarget;
                            if (_lastObjectId isEqualTo "") then {_lastObjectId = str _lastTarget};
                            _previousStillValid = (_lastAssessment getOrDefault ["valid", false])
                                && {_lastObjectId isEqualTo _previousTargetId}
                                && {_lastOperator isEqualTo _bestOperator || {isNull _bestOperator}};
                        };
                        if (!_previousStillValid) then {
                            [_request, _groupNow, _lastOperator, _lastVehicle] call _clearEngagement;
                            _previousTargetId = "";
                            _stats set ["staleEngagementsCleared", (_stats get "staleEngagementsCleared") + 1];
                        };
                    };

                    if (isNull _bestTarget) then {
                        [_request, _groupNow, _bestOperator, _bestVehicle] call _clearEngagement;
                        if (count _entities isEqualTo 0) then {
                            _request set ["engagementStatus", "WAITING_FOR_SENSOR_ENTITY"];
                            _stats set ["waitingForSensorEntity", (_stats get "waitingForSensorEntity") + 1];
                        } else {
                            private _reason = "INVALID_TARGET";
                            {
                                if ((_reasons getOrDefault [_x, 0]) > 0) exitWith {_reason = _x};
                            } forEach ["NOT_KNOWN_BY_OPERATOR", "OUT_OF_RANGE", "NO_LINE_OF_SIGHT", "ROLE_CATEGORY_MISMATCH", "NO_COMPATIBLE_TURRET", "NOT_HOSTILE", "TARGET_NOT_ALIVE"];
                            _request set ["engagementStatus", if (_reason isEqualTo "NO_COMPATIBLE_TURRET") then {"NO_AMMUNITION"} else {_reason}];
                            _request set ["engagementDetail", _reason];
                            switch (_reason) do {
                                case "NOT_KNOWN_BY_OPERATOR": {_stats set ["notKnownByOperator", (_stats get "notKnownByOperator") + 1]};
                                case "OUT_OF_RANGE": {_stats set ["outOfRange", (_stats get "outOfRange") + 1]};
                                case "NO_LINE_OF_SIGHT": {_stats set ["noLineOfSight", (_stats get "noLineOfSight") + 1]};
                                default {_stats set ["invalidTarget", (_stats get "invalidTarget") + 1]};
                            };
                        };
                    } else {
                        private _reserve = _asset getOrDefault ["ammoReserveRounds", (_ammoReserveMap getOrDefault [_role, 1])];
                        if !(_reserve isEqualType 0) then {_reserve = _reserveDefaults getOrDefault [_role, 1]};
                        _reserve = (_reserve max 0) min 10000;
                        private _emergency = _bestTargetPriority getOrDefault ["emergency", false];
                        if (_bestTurretRounds <= _reserve && {!_emergency}) then {
                            [_request, _groupNow, _bestOperator, _bestVehicle] call _clearEngagement;
                            _request set ["engagementStatus", "NO_AMMUNITION"];
                            _request set ["engagementDetail", "AMMO_RESERVE_HOLD"];
                            _request set ["ammoReserveRounds", _reserve];
                            _request set ["ammoRoundsAvailable", _bestTurretRounds];
                            _stats set ["ammoReserveHolds", (_stats get "ammoReserveHolds") + 1];
                        } else {
                            if (_bestTurretRounds <= _reserve && {_emergency}) then {
                                _stats set ["emergencyReserveOverrides", (_stats get "emergencyReserveOverrides") + 1];
                            };
                            _request set ["engagementDetail", "TARGET_PRIORITIZED"];
                            private _switchingTarget = _previousStillValid && {_bestTargetId isNotEqualTo _previousTargetId};
                            private _lastOrderAt = _request getOrDefault ["lastEngagementOrderAt", 0];
                            private _cooldown = if (_switchingTarget) then {8} else {25};
                            private _shouldIssue = true;
                            if (_previousStillValid && {_now - _lastOrderAt < _cooldown}) then {
                                _shouldIssue = false;
                                _request set ["engagementStatus", "ENGAGING"];
                                _stats set ["cooldownSkipped", (_stats get "cooldownSkipped") + 1];
                            };
                            if (_shouldIssue && {_ordersIssued >= _maxOrdersPerCycle}) then {
                                _shouldIssue = false;
                                _request set ["engagementStatus", if (_previousStillValid) then {"ENGAGING"} else {"ORDER_BUDGET_WAIT"}];
                                _stats set ["orderBudgetSkipped", (_stats get "orderBudgetSkipped") + 1];
                            };
                            if (_shouldIssue) then {
                                if (_previousStillValid && {_switchingTarget}) then {
                                    [_request, _groupNow, _lastOperator, _lastVehicle] call _clearEngagement;
                                    _stats set ["targetSwitches", (_stats get "targetSwitches") + 1];
                                };
                                _groupNow setCombatMode "RED";
                                _bestOperator doTarget _bestTarget;
                                _bestOperator doFire _bestTarget;
                                _request set ["engagementStatus", "ENGAGING"];
                                _request set ["engagedTargetId", _bestTargetId];
                                _request set ["engagedTarget", _bestTarget];
                                _request set ["engagedTargetCategory", _bestCategory];
                                _request set ["engagedOperator", _bestOperator];
                                _request set ["engagedVehicle", _bestVehicle];
                                _request set ["engagedTurretPath", _bestTurretPath];
                                _request set ["lastTargetPriority", _bestScore];
                                _request set ["lastTargetEmergency", _emergency];
                                _request set ["lastAmmoReserveRounds", _reserve];
                                _request set ["lastAmmoRoundsAvailable", _bestTurretRounds];
                                _request set ["lastEngagementOrderAt", _now];
                                _request set ["engagementOrders", (_request getOrDefault ["engagementOrders", 0]) + 1];
                                _asset set ["lastEngagedTargetId", _bestTargetId];
                                _asset set ["lastEngagementOrderAt", _now];
                                _asset set ["lastSelectedTurretPath", _bestTurretPath];
                                _assets set [_assetId, _asset];
                                _ordersIssued = _ordersIssued + 1;
                                _stats set ["engagementOrders", (_stats get "engagementOrders") + 1];
                            };
                        };
                    };
                };
            };
        };
        if ((_request getOrDefault ["engagementStatus", ""]) isNotEqualTo "NO_AMMUNITION") then {
            _request set ["engagementDetail", ""];
        };
        _request set ["engagementUpdatedAt", _now];
    };
    _requests set [_requestId, _request];
} forEach (keys _requests);

missionNamespace setVariable ["rav_combat_assets", _assets];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
_stats
