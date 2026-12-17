/*
    Monitors registered combat assets and withdraws worn-down assets to a
    mission-defined, stocked supply point. Service is explicit and inventory
    backed through rav_fnc_serviceAtSupplyPoint. A serviced support request is
    returned to QUEUED so processCombatSupport can reassign it to any eligible
    asset. Personnel losses are tracked; dead units are never recreated.

    call rav_fnc_manageCombatAssets

    Mission controls (all optional):
      rav_combat_asset_management_enabled              true
      rav_combat_asset_rtb_fuel_threshold              0.25
      rav_combat_asset_rtb_damage_threshold            0.45
      rav_combat_asset_casualty_reinforcement_ratio    0.40
*/
if (!isServer) exitWith {createHashMap};

private _now = diag_tickTime;
private _enabled = missionNamespace getVariable ["rav_combat_asset_management_enabled", true];
private _fuelThreshold = ((missionNamespace getVariable ["rav_combat_asset_rtb_fuel_threshold", 0.25]) max 0) min 1;
private _damageThreshold = ((missionNamespace getVariable ["rav_combat_asset_rtb_damage_threshold", 0.45]) max 0) min 1;
private _casualtyThreshold = ((missionNamespace getVariable ["rav_combat_asset_casualty_reinforcement_ratio", 0.40]) max 0) min 1;
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _reserveDefaults = createHashMapFromArray [
    ["ANTI_AIR", 2], ["ANTI_ARMOR", 2], ["ARMOR", 5], ["MECHANIZED", 8], ["GENERAL", 1]
];
private _reserveMap = missionNamespace getVariable ["rav_combat_ammo_reserve_rounds", _reserveDefaults];
if !(_reserveMap isEqualType createHashMap) then {_reserveMap = _reserveDefaults};

private _stats = createHashMapFromArray [
    ["assetsChecked", 0], ["readinessChecks", 0], ["casualtiesTracked", 0],
    ["assetsLost", 0], ["serviceCandidates", 0], ["serviceReturnsStarted", 0],
    ["serviceWaypointsIssued", 0], ["serviceLocalityWaits", 0],
    ["waitingForSupplyPoint", 0], ["assetsServicing", 0],
    ["serviceActions", 0], ["serviceCompleted", 0], ["requestsRequeued", 0],
    ["assetsNeedingReinforcement", 0], ["expiredDuringService", 0],
    ["crewReplacements", 0], ["awaitingCrew", 0]
];

private _clearRequestEngagement = {
    params ["_request", "_group"];
    [_group, _request getOrDefault ["engagedOperator", objNull], _request getOrDefault ["engagedVehicle", objNull]] call rav_fnc_clearCombatSupportEngagement;
    {
        _request deleteAt _x;
    } forEach [
        "engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator",
        "engagedVehicle", "engagedTurretPath", "engagedWeaponClass", "engagedWeaponMaxRange",
        "engagedWeaponRangeKnown"
    ];
    _request set ["engagementStatus", "WITHDRAWING_FOR_SERVICE"];
};

private _restoreAssetAndRequeue = {
    params ["_assetId", "_asset", "_requestId", "_request", "_group", "_needsReinforcement", "_expired"];
    if (!isNull _group && {local _group}) then {
        [_group, true, _asset getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
        private _posture = _asset getOrDefault ["originalPosture", []];
        if (count _posture >= 4) then {
            _group setBehaviourStrong (_posture select 0);
            _group setCombatMode (_posture select 1);
            _group setSpeedMode (_posture select 2);
            _group setFormation (_posture select 3);
        };
    };

    private _assetStatus = if (_needsReinforcement) then {"NEEDS_REINFORCEMENT"} else {"AVAILABLE"};
    _asset set ["status", _assetStatus];
    _asset set ["requestId", ""];
    _asset set ["managementState", _assetStatus];
    {
        _asset deleteAt _x;
    } forEach ["servicePointId", "serviceStartedAt", "serviceCategories", "serviceReason", "serviceRequestId"];
    if (!isNull _group) then {
        _group setVariable ["rav_combat_asset_status", _assetStatus, true];
        _group setVariable ["rav_combat_asset_request", nil, true];
    };
    _assets set [_assetId, _asset];

    if (count _request > 0) then {
        _request set ["assetId", ""];
        _request set ["updatedAt", diag_tickTime];
        _request set ["engagementStatus", "REASSIGNMENT_AFTER_SERVICE"];
        _request set ["targetAssignmentStatus", "REQUEUED_AFTER_SERVICE"];
        if (_expired) then {
            _request set ["status", "EXPIRED"];
            _request set ["terminalAt", diag_tickTime];
            _request set ["failureReason", "Support request expired during asset service return"];
        } else {
            _request set ["status", "QUEUED"];
            _request set ["reassignmentReason", if (_needsReinforcement) then {"ASSET_CASUALTY_ATTRITION"} else {"ASSET_SERVICE_COMPLETE"}];
            {
                _request deleteAt _x;
            } forEach ["taskPosition", "waypointIndex", "lastReferenceTargetPosition", "lastTaskIssuedAt"];
        };
        _requests set [_requestId, _request];
    };
};

{
    private _assetId = _x;
    private _asset = _assets get _assetId;
    _stats set ["assetsChecked", (_stats get "assetsChecked") + 1];
    private _group = _asset getOrDefault ["group", grpNull];
    private _requestId = _asset getOrDefault ["requestId", ""];
    private _request = _requests getOrDefault [_requestId, createHashMap];
    private _requestStatus = _request getOrDefault ["status", ""];
    private _serviceState = _asset getOrDefault ["managementState", ""];
    private _isServiceReturn = _serviceState in ["RETURNING_TO_SERVICE", "AWAITING_SUPPLY", "SERVICING", "WAIT_LOCALITY_SERVICE", "AWAITING_CREW"];
    private _isRecoveryLocked = _serviceState in [
        "RECOVERY_APPROACHING", "RECOVERY_TOWING", "RECOVERY_DETACH_PENDING",
        "AWAITING_RECOVERY", "AWAITING_EXTERNAL_RECOVERY", "LOST"
    ];

    if (isNull _group || {{alive _x} count units _group isEqualTo 0}) then {
        if (_requestId isNotEqualTo "" && {count _request > 0} && {!(_requestStatus in ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"])}) then {
            [_requestId, "Combat asset group destroyed or eliminated", "FAILED"] call rav_fnc_releaseCombatSupport;
            _requests = missionNamespace getVariable ["rav_combat_support_requests", _requests];
            _assets = missionNamespace getVariable ["rav_combat_assets", _assets];
            private _lostAsset = _assets getOrDefault [_assetId, _asset];
            _lostAsset set ["managementState", "LOST"];
            _assets set [_assetId, _lostAsset];
        } else {
            _asset set ["status", "LOST"];
            _asset set ["managementState", "LOST"];
            { _asset deleteAt _x; } forEach ["servicePointId", "serviceStartedAt", "serviceCategories", "serviceReason", "serviceRequestId"];
            _assets set [_assetId, _asset];
        };
        _stats set ["assetsLost", (_stats get "assetsLost") + 1];
    } else {
        private _trackedPersonnel = _asset getOrDefault ["registeredPersonnelUnits", +(units _group)];
        private _livingPersonnel = {!isNull _x && {alive _x}} count _trackedPersonnel;
        private _initialPersonnel = _asset getOrDefault ["registeredPersonnel", count _trackedPersonnel];
        if (_initialPersonnel <= 0) then {_initialPersonnel = count _trackedPersonnel};
        _asset set ["registeredPersonnelUnits", +_trackedPersonnel];
        private _casualties = (_initialPersonnel - _livingPersonnel) max 0;
        private _casualtyRatio = if (_initialPersonnel > 0) then {_casualties / _initialPersonnel} else {0};
        _asset set ["registeredPersonnel", _initialPersonnel];
        _asset set ["livingPersonnel", _livingPersonnel];
        _asset set ["casualties", _casualties];
        _asset set ["casualtyRatio", _casualtyRatio];
        _asset set ["lastManagedAt", _now];
        if (_casualties > 0) then {_stats set ["casualtiesTracked", (_stats get "casualtiesTracked") + _casualties]};

        private _registeredVehicles = _asset getOrDefault ["vehicles", []];
        private _survivingVehicles = _registeredVehicles select {!isNull _x && {alive _x}};
        private _liveVehicles = _survivingVehicles select {local _x};
        private _vehicleLost = (_asset getOrDefault ["requiresVehicle", false]) && {count _survivingVehicles isEqualTo 0};
        if (_vehicleLost) then {
            if (_requestId isNotEqualTo "" && {count _request > 0} && {!(_requestStatus in ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"])}) then {
                [_requestId, "Required combat vehicle destroyed", "FAILED"] call rav_fnc_releaseCombatSupport;
                _requests = missionNamespace getVariable ["rav_combat_support_requests", _requests];
                _assets = missionNamespace getVariable ["rav_combat_assets", _assets];
                private _lostAsset = _assets getOrDefault [_assetId, _asset];
                _lostAsset set ["managementState", "LOST"];
                _assets set [_assetId, _lostAsset];
            } else {
                _asset set ["status", "LOST"];
                _asset set ["managementState", "LOST"];
                _assets set [_assetId, _asset];
            };
            _stats set ["assetsLost", (_stats get "assetsLost") + 1];
        } else {
            if (_isServiceReturn) then {
                if (!local _group) then {
                    _asset set ["managementState", "WAIT_LOCALITY_SERVICE"];
                    _asset set ["status", "WAIT_LOCALITY_SERVICE"];
                    _group setVariable ["rav_combat_asset_status", "WAIT_LOCALITY_SERVICE", true];
                    _stats set ["serviceLocalityWaits", (_stats get "serviceLocalityWaits") + 1];
                } else {
                    private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
                    _stats set ["readinessChecks", (_stats get "readinessChecks") + 1];
                    _asset set ["lastReadiness", _readiness];
                    private _vehicle = _readiness getOrDefault ["vehicle", objNull];
                    if (isNull _vehicle) then {
                        // Recovery arrivals can be uncrewed while their surviving
                        // crew are passengers in the recovery platform. Select the
                        // registered vehicle for servicing even before re-boarding.
                        if (count _liveVehicles > 0) then {_vehicle = _liveVehicles select 0};
                    };
                    private _role = toUpper (_asset getOrDefault ["role", "GENERAL"]);
                    private _ammoReserve = _reserveMap getOrDefault [_role, 1];
                    if (_asset getOrDefault ["ammoReserveRounds", -1] >= 0) then {_ammoReserve = _asset get "ammoReserveRounds"};
                    private _needs = [];
                    if (!isNull _vehicle) then {
                        if ((fuel _vehicle) <= _fuelThreshold) then {_needs pushBack "FUEL"};
                        if ((damage _vehicle) >= _damageThreshold || {!canMove _vehicle}) then {_needs pushBack "REPAIR"};
                        private _platformProfile = _readiness getOrDefault ["platformProfile", createHashMap];
                        if (count _platformProfile isEqualTo 0) then {
                            _platformProfile = [_vehicle] call rav_fnc_analyzeCombatPlatform;
                        };
                        private _platformWeaponCount = _platformProfile getOrDefault ["weaponCount", 0];
                        private _turretSelection = [_platformProfile, _role, ""] call rav_fnc_selectCombatTurret;
                        private _reserveEligibleRounds = _turretSelection getOrDefault ["reserveEligibleRounds", 0];
                        if (_platformWeaponCount > 0 && {_reserveEligibleRounds <= _ammoReserve}) then {_needs pushBack "AMMO"};
                    };
                    private _wounded = {alive _x && {damage _x >= 0.15}} count units _group;
                    if (_wounded > 0) then {_needs pushBack "MEDICAL"};

                    private _needsReinforcement = _casualtyRatio >= _casualtyThreshold && {_casualties > 0};
                    if (count _needs isEqualTo 0) then {
                        private _crewRecovery = [_asset, _vehicle] call rav_fnc_replenishCombatAssetCrew;
                        _stats set ["crewReplacements", (_stats get "crewReplacements") + (_crewRecovery getOrDefault ["replacements", 0])];
                        if !(_crewRecovery getOrDefault ["ready", false]) then {
                            _asset set ["managementState", "AWAITING_CREW"];
                            _asset set ["status", "AWAITING_CREW"];
                            _asset set ["crewRecoveryReason", _crewRecovery getOrDefault ["reason", "CREW_NOT_READY"]];
                            _group setVariable ["rav_combat_asset_status", "AWAITING_CREW", true];
                            _stats set ["awaitingCrew", (_stats get "awaitingCrew") + 1];
                        } else {
                            _needsReinforcement = (_asset getOrDefault ["casualtyRatio", 0]) >= _casualtyThreshold
                                && {(_asset getOrDefault ["casualties", 0]) > 0};
                            [_assetId, _asset, _requestId, _request, _group, _needsReinforcement, (_requestStatus isEqualTo "EXPIRED") || {count _request > 0 && {(_request getOrDefault ["expiresAt", 1e12]) <= _now}}] call _restoreAssetAndRequeue;
                            if ((_request getOrDefault ["expiresAt", 1e12]) <= _now && {count _request > 0}) then {
                                _stats set ["expiredDuringService", (_stats get "expiredDuringService") + 1];
                            } else {
                                _stats set ["serviceCompleted", (_stats get "serviceCompleted") + 1];
                                if (count _request > 0) then {_stats set ["requestsRequeued", (_stats get "requestsRequeued") + 1]};
                            };
                            if (_needsReinforcement) then {_stats set ["assetsNeedingReinforcement", (_stats get "assetsNeedingReinforcement") + 1]};
                        };
                    } else {
                        _asset set ["serviceCategories", +_needs];
                        _asset set ["managementState", "RETURNING_TO_SERVICE"];
                        _asset set ["status", "RETURNING_TO_SERVICE"];
                        _group setVariable ["rav_combat_asset_status", "RETURNING_TO_SERVICE", true];
                        // The support request was already returned to QUEUED when
                        // this asset began withdrawing; do not bind it to the RTB leg.
                        private _pointId = _asset getOrDefault ["servicePointId", ""];
                        private _point = _points getOrDefault [_pointId, createHashMap];
                        private _currentServiceDistance = 1e12;
                        if (count _point > 0 && {(_point getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE"} && {(_point getOrDefault ["side", sideUnknown]) isEqualTo (side _group)}) then {
                            private _servicePosition = _point getOrDefault ["position", []];
                            private _stock = _point getOrDefault ["stock", createHashMap];
                            private _availableCategories = {_stock getOrDefault [_x, 0] >= 1} count _needs;
                            if (_availableCategories > 0 && {count _servicePosition >= 2}) then {
                                private _leaderPosition = getPosATL (leader _group);
                                private _distanceToService = _leaderPosition distance2D _servicePosition;
                                if (!isNull _vehicle && {(_needs findIf {_x in ["FUEL", "REPAIR", "AMMO"]}) >= 0}) then {
                                    _distanceToService = _distanceToService max ((getPosATL _vehicle) distance2D _servicePosition);
                                };
                                _currentServiceDistance = _distanceToService;
                            };
                        };

                        if (_currentServiceDistance <= 30) then {
                            _asset set ["managementState", "SERVICING"];
                            _asset set ["status", "SERVICING"];
                            _group setVariable ["rav_combat_asset_status", "SERVICING", true];
                            _stats set ["assetsServicing", (_stats get "assetsServicing") + 1];
                            {
                                private _category = _x;
                                private _serviceTarget = if (_category isEqualTo "MEDICAL") then {_group} else {_vehicle};
                                if (!isNull _vehicle || {_category isEqualTo "MEDICAL"}) then {
                                    if ([_pointId, _serviceTarget, _category] call rav_fnc_serviceAtSupplyPoint) then {
                                        _stats set ["serviceActions", (_stats get "serviceActions") + 1];
                                    };
                                };
                            } forEach _needs;
                        } else {
                            private _bestPointId = "";
                            private _bestPoint = createHashMap;
                            private _bestScore = -1e12;
                            private _subjectPosition = if (!isNull _vehicle) then {getPosATL _vehicle} else {getPosATL (leader _group)};
                            {
                                private _candidateId = _x;
                                private _candidatePoint = _points get _candidateId;
                                private _stock = _candidatePoint getOrDefault ["stock", createHashMap];
                                if ((_candidatePoint getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE" && {(_candidatePoint getOrDefault ["side", sideUnknown]) isEqualTo (side _group)}) then {
                                    private _coverage = {_stock getOrDefault [_x, 0] >= 1} count _needs;
                                    private _position = _candidatePoint getOrDefault ["position", []];
                                    if (_coverage > 0 && {count _position >= 2}) then {
                                        private _distance = _subjectPosition distance2D _position;
                                        private _score = (_coverage * 10000) - _distance;
                                        if (_score > _bestScore) then {
                                            _bestScore = _score;
                                            _bestPointId = _candidateId;
                                            _bestPoint = _candidatePoint;
                                        };
                                    };
                                };
                            } forEach (keys _points);

                            if (_bestPointId isEqualTo "") then {
                                _asset set ["managementState", "AWAITING_SUPPLY"];
                                _asset set ["status", "AWAITING_SUPPLY"];
                                _asset set ["serviceReason", "NO_STOCKED_SUPPLY_POINT"];
                                _group setVariable ["rav_combat_asset_status", "AWAITING_SUPPLY", true];
                                _stats set ["waitingForSupplyPoint", (_stats get "waitingForSupplyPoint") + 1];
                            } else {
                                private _destination = _bestPoint get "position";
                                private _destinationChanged = (_asset getOrDefault ["servicePointId", ""]) isNotEqualTo _bestPointId;
                                private _needsWaypoint = _destinationChanged || {_serviceState in ["AWAITING_SUPPLY", "WAIT_LOCALITY_SERVICE"]} || {count (waypoints _group) isEqualTo 0};
                                if (_needsWaypoint) then {
                                    private _waypointIndex = [_group, _destination, _role] call rav_fnc_issueCombatSupportWaypoint;
                                    if (_waypointIndex >= 0) then {
                                        _asset set ["servicePointId", _bestPointId];
                                        _asset set ["serviceStartedAt", _asset getOrDefault ["serviceStartedAt", _now]];
                                        _asset set ["managementState", "RETURNING_TO_SERVICE"];
                                        _asset set ["status", "RETURNING_TO_SERVICE"];
                                        _group setVariable ["rav_combat_asset_status", "RETURNING_TO_SERVICE", true];
                                        _stats set ["serviceWaypointsIssued", (_stats get "serviceWaypointsIssued") + 1];
                                    };
                                } else {
                                    _asset set ["servicePointId", _bestPointId];
                                    _asset set ["managementState", "RETURNING_TO_SERVICE"];
                                };
                                _stats set ["serviceCandidates", (_stats get "serviceCandidates") + 1];
                            };
                        };
                    };
                };
            } else {
                if (_enabled && {
                    (_requestStatus in ["DEPLOYING", "ON_STATION", "WAIT_LOCALITY"])
                    || {(_asset getOrDefault ["status", ""]) isEqualTo "AVAILABLE"}
                } && {local _group}) then {
                    private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
                    _stats set ["readinessChecks", (_stats get "readinessChecks") + 1];
                    _asset set ["lastReadiness", _readiness];
                    private _vehicle = _readiness getOrDefault ["vehicle", objNull];
                    if (isNull _vehicle) then {
                        private _crewedVehicleIndex = _liveVehicles findIf {
                            {alive _x && {!isPlayer _x} && {local _x}} count crew _x > 0
                        };
                        if (_crewedVehicleIndex >= 0) then {_vehicle = _liveVehicles select _crewedVehicleIndex};
                    };
                    private _role = toUpper (_asset getOrDefault ["role", "GENERAL"]);
                    private _ammoReserve = _reserveMap getOrDefault [_role, 1];
                    if (_asset getOrDefault ["ammoReserveRounds", -1] >= 0) then {_ammoReserve = _asset get "ammoReserveRounds"};
                    private _needs = [];
                    if (!isNull _vehicle) then {
                        if ((fuel _vehicle) <= _fuelThreshold) then {_needs pushBack "FUEL"};
                        if ((damage _vehicle) >= _damageThreshold || {!canMove _vehicle}) then {_needs pushBack "REPAIR"};
                        private _platformProfile = _readiness getOrDefault ["platformProfile", createHashMap];
                        private _platformWeaponCount = _platformProfile getOrDefault ["weaponCount", 0];
                        private _reserveEligibleRounds = _readiness getOrDefault ["reserveEligibleRounds", 0];
                        if (_platformWeaponCount > 0 && {_reserveEligibleRounds <= _ammoReserve}) then {_needs pushBack "AMMO"};
                    };
                    if ({alive _x && {damage _x >= 0.15}} count units _group > 0) then {_needs pushBack "MEDICAL"};
                    private _needsReinforcement = _casualtyRatio >= _casualtyThreshold && {_casualties > 0};
                    if (count _needs > 0 || {_needsReinforcement}) then {
                        _stats set ["serviceCandidates", (_stats get "serviceCandidates") + 1];
                        if (count _request > 0) then {
                            [_request, _group] call _clearRequestEngagement;
                            // Free the support task immediately. The standard allocator
                            // can assign it to a different ready asset while this one RTBs.
                            _request set ["status", "QUEUED"];
                            _request set ["assetId", ""];
                            _request set ["updatedAt", _now];
                            _request set ["reassignmentReason", "ASSET_WITHDRAWING_FOR_SERVICE"];
                            _requests set [_requestId, _request];
                            _asset set ["serviceRequestId", _requestId];
                            _stats set ["requestsRequeued", (_stats get "requestsRequeued") + 1];
                        };
                        _asset set ["requestId", ""];
                        _group setVariable ["rav_combat_asset_request", nil, true];
                        _asset set ["managementState", "RETURNING_TO_SERVICE"];
                        _asset set ["status", "RETURNING_TO_SERVICE"];
                        _asset set ["serviceCategories", +_needs];
                        _asset set ["serviceStartedAt", _now];
                        _group setVariable ["rav_combat_asset_status", "RETURNING_TO_SERVICE", true];
                        _group setBehaviourStrong "AWARE";
                        _group setCombatMode "YELLOW";
                        _group setSpeedMode "NORMAL";
                        _group setFormation "WEDGE";
                        _stats set ["serviceReturnsStarted", (_stats get "serviceReturnsStarted") + 1];
                        if (_needsReinforcement && {count _needs isEqualTo 0}) then {
                            [_assetId, _asset, _requestId, _request, _group, true, false] call _restoreAssetAndRequeue;
                            _stats set ["assetsNeedingReinforcement", (_stats get "assetsNeedingReinforcement") + 1];
                        } else {
                            private _bestPointId = "";
                            private _bestPoint = createHashMap;
                            private _bestScore = -1e12;
                            private _subjectPosition = if (!isNull _vehicle) then {getPosATL _vehicle} else {getPosATL (leader _group)};
                            {
                                private _candidateId = _x;
                                private _candidatePoint = _points get _candidateId;
                                private _stock = _candidatePoint getOrDefault ["stock", createHashMap];
                                if ((_candidatePoint getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE" && {(_candidatePoint getOrDefault ["side", sideUnknown]) isEqualTo (side _group)}) then {
                                    private _coverage = {_stock getOrDefault [_x, 0] >= 1} count _needs;
                                    private _position = _candidatePoint getOrDefault ["position", []];
                                    if (_coverage > 0 && {count _position >= 2}) then {
                                        private _distance = _subjectPosition distance2D _position;
                                        private _score = (_coverage * 10000) - _distance;
                                        if (_score > _bestScore) then {_bestScore = _score; _bestPointId = _candidateId; _bestPoint = _candidatePoint};
                                    };
                                };
                            } forEach (keys _points);
                            if (_bestPointId isNotEqualTo "") then {
                                private _waypointIndex = [_group, _bestPoint get "position", _role] call rav_fnc_issueCombatSupportWaypoint;
                                if (_waypointIndex >= 0) then {
                                    _asset set ["servicePointId", _bestPointId];
                                    _asset set ["managementState", "RETURNING_TO_SERVICE"];
                                    _stats set ["serviceWaypointsIssued", (_stats get "serviceWaypointsIssued") + 1];
                                };
                            } else {
                                _asset set ["managementState", "AWAITING_SUPPLY"];
                                _asset set ["status", "AWAITING_SUPPLY"];
                                _asset set ["serviceReason", "NO_STOCKED_SUPPLY_POINT"];
                                _group setVariable ["rav_combat_asset_status", "AWAITING_SUPPLY", true];
                                _stats set ["waitingForSupplyPoint", (_stats get "waitingForSupplyPoint") + 1];
                            };
                        };
                    };
                } else {
                    // Attrition is recorded even when automatic service is disabled.
                    // An idle depleted asset must not be offered to the allocator.
                    if (!_isRecoveryLocked && {_requestId isEqualTo ""} && {_casualties > 0} && {_casualtyRatio >= _casualtyThreshold}) then {
                        _asset set ["status", "NEEDS_REINFORCEMENT"];
                        _asset set ["managementState", "NEEDS_REINFORCEMENT"];
                        _group setVariable ["rav_combat_asset_status", "NEEDS_REINFORCEMENT", true];
                        _stats set ["assetsNeedingReinforcement", (_stats get "assetsNeedingReinforcement") + 1];
                    };
                };
            };
        };
        _assets set [_assetId, _asset];
    };
} forEach (keys _assets);

missionNamespace setVariable ["rav_combat_assets", _assets];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
missionNamespace setVariable ["rav_combat_asset_management_stats", _stats];
_stats
