/*
    Recovers severely damaged, immobilized combat vehicles to a stocked repair
    point using registered AI recovery vehicles. CarX targets use native
    setTowParent towing. TankX targets use a rope-only tracked winch path; that
    path deliberately never calls setTowParent. Modded classes are resolved
    through inherited CfgVehicles simulation values or mission profiles.

    call rav_fnc_processCombatAssetRecovery
*/
if (!isServer) exitWith {createHashMap};
private _now = diag_tickTime;
private _enabled = missionNamespace getVariable ["rav_combat_asset_recovery_enabled", true];
private _damageThreshold = ((missionNamespace getVariable ["rav_combat_asset_recovery_damage_threshold", 0.75]) max 0.50) min 0.99;
private _approachDistance = ((missionNamespace getVariable ["rav_combat_asset_recovery_attach_distance", 20]) max 8) min 40;
private _arrivalDistance = ((missionNamespace getVariable ["rav_combat_asset_recovery_arrival_distance", 25]) max 15) min 28;
private _timeout = ((missionNamespace getVariable ["rav_combat_asset_recovery_timeout", 1800]) max 120) min 7200;
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _recoveryAssets = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
private _stats = createHashMapFromArray [
    ["assetsChecked", 0], ["recoveryRequests", 0], ["recoveryAssetsDispatched", 0],
    ["vehiclesTowed", 0], ["recoveryCompleted", 0], ["recoveryFailed", 0],
    ["waitingRecoveryAsset", 0], ["waitingRepairPoint", 0],
    ["waitingCrewEvacuation", 0], ["externalRecoveryRequired", 0],
    ["recoveryTimeouts", 0], ["trackedWinchDispatches", 0],
    ["trackedWinchOperations", 0], ["trackedWinchCompleted", 0],
    ["moddedVehicleTargets", 0], ["profiledVehicleTargets", 0],
    ["customRecoveryHandlersUsed", 0]
];

private _findRepairPoint = {
    params ["_side", "_position"];
    private _bestId = "";
    private _bestPoint = createHashMap;
    private _bestDistance = 1e12;
    {
        private _pointId = _x;
        private _point = _points get _pointId;
        private _stock = _point getOrDefault ["stock", createHashMap];
        private _pointPosition = _point getOrDefault ["position", []];
        if (
            (_point getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE" &&
            {(_point getOrDefault ["side", sideUnknown]) isEqualTo _side} &&
            {_stock getOrDefault ["REPAIR", 0] >= 1} &&
            {count _pointPosition >= 2}
        ) then {
            private _distance = _position distance2D _pointPosition;
            if (_distance < _bestDistance) then {
                _bestDistance = _distance;
                _bestId = _pointId;
                _bestPoint = _point;
            };
        };
    } forEach (keys _points);
    [_bestId, _bestPoint, _bestDistance]
};

private _requeueAssetRequest = {
    params ["_asset", "_group"];
    private _requestId = _asset getOrDefault ["requestId", ""];
    if (_requestId isEqualTo "") exitWith {""};
    private _request = _requests getOrDefault [_requestId, createHashMap];
    if (count _request isEqualTo 0) exitWith {_asset set ["requestId", ""]; ""};
    private _status = _request getOrDefault ["status", ""];
    if (_status in ["RELEASED", "COMPLETE", "EXPIRED", "CANCELLED", "FAILED", "UNREGISTERED"]) exitWith {
        _asset set ["requestId", ""];
        ""
    };
    [_group, _request getOrDefault ["engagedOperator", objNull], _request getOrDefault ["engagedVehicle", objNull]] call rav_fnc_clearCombatSupportEngagement;
    {
        _request deleteAt _x;
    } forEach ["engagedTarget", "engagedTargetId", "engagedTargetCategory", "engagedOperator", "engagedVehicle", "engagedTurretPath", "engagedWeaponClass", "engagedWeaponMaxRange", "engagedWeaponRangeKnown"];
    if (!isNull _group && {local _group}) then {
        [_group, false, -1] call rav_fnc_clearCombatSupportWaypoint;
    };
    _request set ["assetId", ""];
    _request set ["engagementStatus", "ASSET_WITHDRAWING_FOR_RECOVERY"];
    _request set ["targetAssignmentStatus", "REQUEUED_FOR_RECOVERY"];
    _request set ["updatedAt", _now];
    if ((_request getOrDefault ["expiresAt", 0]) > _now) then {
        _request set ["status", "QUEUED"];
        _request set ["reassignmentReason", "ASSET_VEHICLE_RECOVERY"];
    } else {
        _request set ["status", "EXPIRED"];
        _request set ["terminalAt", _now];
    };
    _requests set [_requestId, _request];
    _asset set ["requestId", ""];
    _requestId
};

private _releaseRecoveryPlatform = {
    params ["_recoveryRecord", "_targetAsset", "_failed"];
    private _towVehicle = _recoveryRecord getOrDefault ["vehicle", objNull];
    private _targetVehicle = _recoveryRecord getOrDefault ["targetVehicle", objNull];
    private _rope = _recoveryRecord getOrDefault ["rope", objNull];
    if (!isNull _rope) then {ropeDestroy _rope};
    private _detachPending = false;
    if (!isNull _targetVehicle) then {
        // Only CarX targets can have a native tow-parent relationship. The
        // tracked winch strategy is rope-only and must never call setTowParent.
        private _towMode = _recoveryRecord getOrDefault ["towMode", "NATIVE_CAR_TOW"];
        if (_towMode isEqualTo "NATIVE_CAR_TOW") then {
            if (!isNull _towVehicle && {getTowParent _targetVehicle isEqualTo _towVehicle}) then {
                _targetVehicle setTowParent objNull;
            };
            _detachPending = !isNull _towVehicle && {getTowParent _targetVehicle isEqualTo _towVehicle};
        };
        if (!_detachPending) then {_targetVehicle lock false};
    };
    if (_detachPending) exitWith {
        _recoveryRecord set ["status", "DETACH_PENDING"];
        _recoveryRecord set ["detachRetryAt", diag_tickTime];
        _recoveryRecord set ["rope", objNull];
        private _recoveryId = _recoveryRecord getOrDefault ["id", ""];
        if (_recoveryId isNotEqualTo "") then {_recoveryAssets set [_recoveryId, _recoveryRecord]};
        if (count _targetAsset > 0) then {
            _targetAsset set ["managementState", "RECOVERY_DETACH_PENDING"];
            _targetAsset set ["status", "RECOVERY_DETACH_PENDING"];
        };
        false
    };
    // On a failed tow, return evacuated survivors to foot near their original
    // vehicle. They remain members of the combat asset group and can board it
    // after a later recovery attempt or be replaced from reserve rosters.
    private _evacuatedCrew = _recoveryRecord getOrDefault ["evacuatedCrew", []];
    private _rendezvous = if (!isNull _targetVehicle) then {getPosATL _targetVehicle} else {
        if (!isNull _towVehicle) then {getPosATL _towVehicle} else {[0,0,0]}
    };
    if (_failed && {!isNull _towVehicle}) then {
        {
            if (!isNull _x && {alive _x} && {local _x} && {vehicle _x isEqualTo _towVehicle}) then {
                moveOut _x;
                _x doMove _rendezvous;
            };
        } forEach _evacuatedCrew;
    };
    private _recoveryGroup = _recoveryRecord getOrDefault ["group", grpNull];
    if (!isNull _recoveryGroup && {local _recoveryGroup}) then {
        [_recoveryGroup, true, _recoveryRecord getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
        private _posture = _recoveryRecord getOrDefault ["originalPosture", []];
        if (count _posture >= 4) then {
            _recoveryGroup setBehaviourStrong (_posture select 0);
            _recoveryGroup setCombatMode (_posture select 1);
            _recoveryGroup setSpeedMode (_posture select 2);
            _recoveryGroup setFormation (_posture select 3);
        };
        _recoveryGroup setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true];
    };
    if (!isNull _towVehicle) then {_towVehicle setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true]};
    _recoveryRecord set ["status", "AVAILABLE"];
    _recoveryRecord set ["targetAssetId", ""];
    _recoveryRecord set ["targetVehicle", objNull];
    _recoveryRecord set ["rope", objNull];
    _recoveryRecord deleteAt "repairPointId";
    _recoveryRecord deleteAt "towMode";
    _recoveryRecord deleteAt "targetProfileSource";
    _recoveryRecord deleteAt "evacuatedCrew";
    private _recoveryId = _recoveryRecord getOrDefault ["id", ""];
    if (_recoveryId isNotEqualTo "") then {_recoveryAssets set [_recoveryId, _recoveryRecord]};
    if (_failed && {count _targetAsset > 0}) then {
        _targetAsset set ["managementState", "AWAITING_RECOVERY"];
        _targetAsset set ["status", "AWAITING_RECOVERY"];
        _targetAsset set ["recoveryReason", "RECOVERY_PLATFORM_OR_TOW_FAILED"];
        {
            _targetAsset deleteAt _x;
        } forEach ["recoveryAssetId", "recoveryTransportVehicle", "recoveryEvacuatedCrew"];
    };
};

// Advance recovery platforms already dispatched on a recovery task.
{
    private _recoveryId = _x;
    private _recoveryRecord = _recoveryAssets get _recoveryId;
    private _recoveryStatus = _recoveryRecord getOrDefault ["status", ""];
    if (_recoveryStatus in ["APPROACHING", "WAITING_FOR_CREW_CAPACITY", "TOWING", "DETACH_PENDING"]) then {
        private _targetAssetId = _recoveryRecord getOrDefault ["targetAssetId", ""];
        private _targetAsset = _assets getOrDefault [_targetAssetId, createHashMap];
        private _targetVehicle = _recoveryRecord getOrDefault ["targetVehicle", objNull];
        private _towVehicle = _recoveryRecord getOrDefault ["vehicle", objNull];
        private _recoveryGroup = _recoveryRecord getOrDefault ["group", grpNull];
        private _repairPointId = _recoveryRecord getOrDefault ["repairPointId", ""];
        private _repairPoint = _points getOrDefault [_repairPointId, createHashMap];
        private _failed = isNull _targetVehicle || {!alive _targetVehicle} || {isNull _towVehicle} || {!alive _towVehicle} || {isNull _recoveryGroup};
        private _timedOut = _now - (_recoveryRecord getOrDefault ["assignedAt", _now]) > _timeout;
        if (!_failed && {count _targetAsset > 0} && {count _repairPoint > 0} && {_timedOut}) then {
            _stats set ["recoveryTimeouts", (_stats get "recoveryTimeouts") + 1];
            if (!local _recoveryGroup || {!local _towVehicle}) then {
                // Locality may migrate while the recovery platform is active.
                _recoveryRecord set ["assignedAt", _now];
                _recoveryAssets set [_recoveryId, _recoveryRecord];
            } else {
                private _retryPosition = if (_recoveryStatus in ["TOWING", "DETACH_PENDING"]) then {
                    _repairPoint getOrDefault ["position", []]
                } else {
                    getPosATL _targetVehicle
                };
                private _retryWaypoint = [_recoveryGroup, _retryPosition, "RECOVERY"] call rav_fnc_issueCombatSupportWaypoint;
                if (_retryWaypoint >= 0) then {
                    _recoveryRecord set ["assignedAt", _now];
                    _recoveryRecord set ["lastRecoveryRetryAt", _now];
                    _recoveryAssets set [_recoveryId, _recoveryRecord];
                } else {
                    _failed = true;
                };
            };
        };
        if (_failed || {count _targetAsset isEqualTo 0} || {count _repairPoint isEqualTo 0}) then {
            [_recoveryRecord, _targetAsset, true] call _releaseRecoveryPlatform;
            _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
        } else {
            if (_recoveryStatus in ["APPROACHING", "WAITING_FOR_CREW_CAPACITY"]) then {
                if (!local _towVehicle || {!local _recoveryGroup} || {!local _targetVehicle}) then {
                    _stats set ["waitingRecoveryAsset", (_stats get "waitingRecoveryAsset") + 1];
                } else {
                    private _distance = (getPosATL _towVehicle) distance2D (getPosATL _targetVehicle);
                    if (_distance <= _approachDistance) then {
                        private _targetCrew = (crew _targetVehicle) select {alive _x};
                        private _playerCrew = _targetCrew select {isPlayer _x};
                        private _nonLocalCrew = _targetCrew select {!local _x};
                        private _cargoSeats = (fullCrew [_towVehicle, "cargo", true]) select {isNull (_x param [0, objNull])};
                        if (count _playerCrew > 0 || {count _nonLocalCrew > 0} || {count _cargoSeats < count _targetCrew}) then {
                            _recoveryRecord set ["status", "WAITING_FOR_CREW_CAPACITY"];
                            _recoveryAssets set [_recoveryId, _recoveryRecord];
                            _stats set ["waitingCrewEvacuation", (_stats get "waitingCrewEvacuation") + 1];
                        } else {
                            private _evacuated = +(_recoveryRecord getOrDefault ["evacuatedCrew", []]);
                            private _evacuationFailed = false;
                            {
                                private _unit = _x;
                                private _seatRow = _cargoSeats select 0;
                                _cargoSeats deleteAt 0;
                                private _cargoIndex = _seatRow param [2, -1, [0]];
                                moveOut _unit;
                                if (_cargoIndex >= 0) then {_unit moveInCargo [_towVehicle, _cargoIndex]};
                                if (vehicle _unit isEqualTo _towVehicle) then {
                                    _evacuated pushBackUnique _unit;
                                } else {
                                    _evacuationFailed = true;
                                };
                            } forEach _targetCrew;

                            if (_evacuationFailed) then {
                                _recoveryRecord set ["evacuatedCrew", _evacuated];
                                _recoveryRecord set ["status", "WAITING_FOR_CREW_CAPACITY"];
                                _recoveryAssets set [_recoveryId, _recoveryRecord];
                                _stats set ["waitingCrewEvacuation", (_stats get "waitingCrewEvacuation") + 1];
                            } else {
                                _towVehicle enableRopeAttach true;
                                _targetVehicle enableRopeAttach true;
                                private _ropeLength = _recoveryRecord getOrDefault ["ropeLength", 8];
                                _targetVehicle lock true;
                                private _rope = ropeCreate [_towVehicle, [0, -5, 0], _targetVehicle, [0, 2, 0], _ropeLength];
                                if (isNull _rope) then {
                                    _recoveryRecord set ["evacuatedCrew", _evacuated];
                                    _recoveryRecord set ["rope", objNull];
                                    [_recoveryRecord, _targetAsset, true] call _releaseRecoveryPlatform;
                                    _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
                                } else {
                                    private _towMode = _recoveryRecord getOrDefault ["towMode", "NATIVE_CAR_TOW"];
                                    private _towLineReady = false;
                                    if (_towMode isEqualTo "NATIVE_CAR_TOW") then {
                                        _targetVehicle setTowParent _towVehicle;
                                        _towLineReady = getTowParent _targetVehicle isEqualTo _towVehicle;
                                    } else {
                                        if (_towMode isEqualTo "TRACKED_WINCH") then {
                                            // TankX and explicitly profiled modded tracked targets
                                            // use only the PhysX rope; native tow-parent is unsupported.
                                            _towLineReady = _rope in (ropes _towVehicle);
                                        };
                                    };
                                    if (!_towLineReady) then {
                                        _recoveryRecord set ["evacuatedCrew", _evacuated];
                                        _recoveryRecord set ["rope", _rope];
                                        [_recoveryRecord, _targetAsset, true] call _releaseRecoveryPlatform;
                                        _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
                                    } else {
                                        private _destination = _repairPoint getOrDefault ["position", []];
                                        private _waypoint = [_recoveryGroup, _destination, "RECOVERY"] call rav_fnc_issueCombatSupportWaypoint;
                                        if (_waypoint < 0) then {
                                            _recoveryRecord set ["evacuatedCrew", _evacuated];
                                            _recoveryRecord set ["rope", _rope];
                                            [_recoveryRecord, _targetAsset, true] call _releaseRecoveryPlatform;
                                            _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
                                        } else {
                                            _recoveryRecord set ["status", "TOWING"];
                                            _recoveryRecord set ["rope", _rope];
                                            _recoveryRecord set ["evacuatedCrew", _evacuated];
                                            if (_towMode isEqualTo "TRACKED_WINCH") then {
                                                _stats set ["trackedWinchOperations", (_stats get "trackedWinchOperations") + 1];
                                            };
                                            _recoveryRecord set ["towingStartedAt", _now];
                                            _recoveryAssets set [_recoveryId, _recoveryRecord];
                                            _towVehicle setVariable ["rav_vehicle_recovery_status", "TOWING", true];
                                            _recoveryGroup setVariable ["rav_vehicle_recovery_status", "TOWING", true];
                                            _targetAsset set ["managementState", "RECOVERY_TOWING"];
                                            _targetAsset set ["status", "RECOVERY_TOWING"];
                                            _assets set [_targetAssetId, _targetAsset];
                                            _stats set ["vehiclesTowed", (_stats get "vehiclesTowed") + 1];
                                        };
                                    };
                                };
                            };
                        };
                    };
                };
            } else {
                if (!local _towVehicle || {!local _targetVehicle} || {!local _recoveryGroup}) then {
                    _stats set ["waitingRecoveryAsset", (_stats get "waitingRecoveryAsset") + 1];
                } else {
                private _pointPosition = _repairPoint getOrDefault ["position", []];
                private _towAtPoint = (getPosATL _towVehicle) distance2D _pointPosition <= _arrivalDistance;
                private _targetAtPoint = (getPosATL _targetVehicle) distance2D _pointPosition <= _arrivalDistance;
                private _arrivedAtRepairPoint = _towAtPoint && {_targetAtPoint};
                private _towMode = _recoveryRecord getOrDefault ["towMode", "NATIVE_CAR_TOW"];
                private _rope = _recoveryRecord getOrDefault ["rope", objNull];
                private _ropeValid = !isNull _rope && {_rope in (ropes _towVehicle)};
                private _towLineValid = if (_towMode isEqualTo "NATIVE_CAR_TOW") then {
                    getTowParent _targetVehicle isEqualTo _towVehicle && {_ropeValid}
                } else {
                    _towMode isEqualTo "TRACKED_WINCH" && {_ropeValid}
                };
                if (!_towLineValid && {!_arrivedAtRepairPoint}) then {
                    [_recoveryRecord, _targetAsset, true] call _releaseRecoveryPlatform;
                    _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
                } else {
                    if (_arrivedAtRepairPoint) then {
                        if (!isNull _rope) then {ropeDestroy _rope};
                        if (_towMode isEqualTo "NATIVE_CAR_TOW" && {getTowParent _targetVehicle isEqualTo _towVehicle}) then {
                            _targetVehicle setTowParent objNull;
                        };
                        if (_towMode isEqualTo "NATIVE_CAR_TOW" && {getTowParent _targetVehicle isEqualTo _towVehicle}) then {
                            _recoveryRecord set ["status", "DETACH_PENDING"];
                            _recoveryRecord set ["rope", objNull];
                            _recoveryRecord set ["detachRetryAt", _now];
                            _recoveryAssets set [_recoveryId, _recoveryRecord];
                            _targetAsset set ["managementState", "RECOVERY_DETACH_PENDING"];
                            _targetAsset set ["status", "RECOVERY_DETACH_PENDING"];
                            _assets set [_targetAssetId, _targetAsset];
                            _stats set ["waitingRecoveryAsset", (_stats get "waitingRecoveryAsset") + 1];
                        } else {
                        _targetVehicle lock false;
                        private _evacuated = _recoveryRecord getOrDefault ["evacuatedCrew", []];
                        _targetAsset set ["recoveryTransportVehicle", _towVehicle];
                        _targetAsset set ["recoveryEvacuatedCrew", +_evacuated];
                        _targetAsset set ["recoveryAssetId", _recoveryId];
                        _targetAsset set ["servicePointId", _repairPointId];
                        _targetAsset set ["managementState", "RETURNING_TO_SERVICE"];
                        _targetAsset set ["status", "RETURNING_TO_SERVICE"];
                        private _targetGroup = _targetAsset getOrDefault ["group", grpNull];
                        if (!isNull _targetGroup) then {_targetGroup setVariable ["rav_combat_asset_status", "RETURNING_TO_SERVICE", true]};
                        _assets set [_targetAssetId, _targetAsset];
                        _recoveryRecord set ["status", "AWAITING_CREW_TRANSFER"];
                        _recoveryRecord set ["rope", objNull];
                        _recoveryRecord set ["recoveredAt", _now];
                        _recoveryAssets set [_recoveryId, _recoveryRecord];
                        _stats set ["recoveryCompleted", (_stats get "recoveryCompleted") + 1];
                        if (_towMode isEqualTo "TRACKED_WINCH") then {
                            _stats set ["trackedWinchCompleted", (_stats get "trackedWinchCompleted") + 1];
                        };
                        };
                    };
                };
                };
            };
        };
    };
} forEach (keys _recoveryAssets);

if (_enabled) then {
    private _newRecoveryBudget = 2;
    {
        private _assetId = _x;
        private _asset = _assets get _assetId;
        _stats set ["assetsChecked", (_stats get "assetsChecked") + 1];
        private _managementState = _asset getOrDefault ["managementState", ""];
        if !(_managementState in ["RECOVERY_APPROACHING", "RECOVERY_TOWING", "RECOVERY_DETACH_PENDING", "AWAITING_CREW", "LOST"]) then {
            private _group = _asset getOrDefault ["group", grpNull];
            private _requiresVehicle = _asset getOrDefault ["requiresVehicle", false];
            private _vehicles = (_asset getOrDefault ["vehicles", []]) select {!isNull _x && {alive _x} && {local _x}};
            if (_requiresVehicle && {!isNull _group} && {local _group} && {count _vehicles > 0}) then {
                private _damagedVehicleIndex = _vehicles findIf {damage _x >= _damageThreshold || {!canMove _x}};
                if (_damagedVehicleIndex >= 0 && {_newRecoveryBudget > 0}) then {
                    private _targetVehicle = _vehicles select _damagedVehicleIndex;
                    private _targetProfile = [_targetVehicle, "TARGET"] call rav_fnc_getVehicleRecoveryProfile;
                    private _targetSimulation = _targetProfile getOrDefault ["simulation", ""];
                    private _targetMode = _targetProfile getOrDefault ["targetMode", "EXTERNAL"];
                    if (_targetProfile getOrDefault ["isNonstandardSimulation", false]) then {
                        _stats set ["moddedVehicleTargets", (_stats get "moddedVehicleTargets") + 1];
                    };
                    if ((_targetProfile getOrDefault ["profileSource", "DEFAULT"]) isNotEqualTo "DEFAULT") then {
                        _stats set ["profiledVehicleTargets", (_stats get "profiledVehicleTargets") + 1];
                    };
                    _targetVehicle setVariable ["rav_asset_side", side _group, true];
                    [_asset, _group] call _requeueAssetRequest;
                    private _repairSelection = [side _group, getPosATL _targetVehicle] call _findRepairPoint;
                    private _repairPointId = _repairSelection select 0;
                    private _repairPoint = _repairSelection select 1;
                    if ({isPlayer _x} count crew _targetVehicle > 0) then {
                        _asset set ["managementState", "AWAITING_EXTERNAL_RECOVERY"];
                        _asset set ["status", "AWAITING_EXTERNAL_RECOVERY"];
                        _asset set ["recoveryReason", "PLAYER_OCCUPIED_VEHICLE"];
                        _stats set ["externalRecoveryRequired", (_stats get "externalRecoveryRequired") + 1];
                    } else {
                    if (_repairPointId isEqualTo "") then {
                        _asset set ["managementState", "AWAITING_RECOVERY"];
                        _asset set ["status", "AWAITING_RECOVERY"];
                        _asset set ["recoveryReason", "NO_STOCKED_REPAIR_POINT"];
                        _stats set ["waitingRepairPoint", (_stats get "waitingRepairPoint") + 1];
                    } else {
                        private _repairPosition = _repairPoint get "position";
                        if ((getPosATL _targetVehicle) distance2D _repairPosition <= _arrivalDistance) then {
                            [_asset, _group] call _requeueAssetRequest;
                            _asset set ["servicePointId", _repairPointId];
                            _asset set ["managementState", "RETURNING_TO_SERVICE"];
                            _asset set ["status", "RETURNING_TO_SERVICE"];
                            _group setVariable ["rav_combat_asset_status", "RETURNING_TO_SERVICE", true];
                            _stats set ["recoveryCompleted", (_stats get "recoveryCompleted") + 1];
                        } else {
                            if !(_targetMode in ["CAR_TOW", "TRACKED_WINCH"]) then {
                                private _handler = _targetProfile getOrDefault ["handler", {}];
                                private _handled = false;
                                if (_targetMode isEqualTo "CUSTOM_HANDLER" && {(_targetProfile getOrDefault ["hasHandler", false])} && {_handler isEqualType {}}) then {
                                    _stats set ["customRecoveryHandlersUsed", (_stats get "customRecoveryHandlersUsed") + 1];
                                    private _handlerResult = [_assetId, _asset, _targetVehicle, _repairPointId, _repairPoint] call _handler;
                                    _handled = if (_handlerResult isEqualType true) then {_handlerResult} else {
                                        if (_handlerResult isEqualType createHashMap) then {_handlerResult getOrDefault ["complete", false]} else {false}
                                    };
                                };
                                if (_handled) then {
                                    [_asset, _group] call _requeueAssetRequest;
                                    _asset set ["servicePointId", _repairPointId];
                                    _asset set ["managementState", "RETURNING_TO_SERVICE"];
                                    _asset set ["status", "RETURNING_TO_SERVICE"];
                                    _stats set ["recoveryCompleted", (_stats get "recoveryCompleted") + 1];
                                } else {
                                    _asset set ["managementState", "AWAITING_EXTERNAL_RECOVERY"];
                                    _asset set ["status", "AWAITING_EXTERNAL_RECOVERY"];
                                    _asset set ["recoveryReason", format ["RECOVERY_MODE_UNAVAILABLE_%1_%2", _targetMode, toUpper _targetSimulation]];
                                    [_asset, _group] call _requeueAssetRequest;
                                    _stats set ["externalRecoveryRequired", (_stats get "externalRecoveryRequired") + 1];
                                };
                            } else {
                                private _bestRecoveryId = "";
                                private _bestRecovery = createHashMap;
                                private _bestScore = -1e12;
                                private _targetCrewCount = {alive _x} count crew _targetVehicle;
                                {
                                    private _candidateId = _x;
                                    private _candidate = _recoveryAssets get _candidateId;
                                    private _towVehicle = _candidate getOrDefault ["vehicle", objNull];
                                    private _towGroup = _candidate getOrDefault ["group", grpNull];
                                    if (
                                        (_candidate getOrDefault ["status", ""]) isEqualTo "AVAILABLE" &&
                                        {(_candidate getOrDefault ["side", sideUnknown]) isEqualTo (side _group)} &&
                                        {!isNull _towVehicle} && {alive _towVehicle} && {local _towVehicle} &&
                                        {!isNull _towGroup} && {local _towGroup} &&
                                        {alive (driver _towVehicle)} && {!isPlayer (driver _towVehicle)} &&
                                        {canMove _towVehicle} && {fuel _towVehicle >= 0.15} && {damage _towVehicle < 0.75} &&
                                        {(fullCrew [_towVehicle, "cargo", true] select {isNull (_x param [0, objNull])}) isNotEqualTo [] || {_targetCrewCount isEqualTo 0}}
                                    ) then {
                                        private _distance = (getPosATL _towVehicle) distance2D (getPosATL _targetVehicle);
                                        private _score = (_candidate getOrDefault ["priority", 50]) * 10 - (_distance / 100);
                                        if (_score > _bestScore) then {_bestScore = _score; _bestRecoveryId = _candidateId; _bestRecovery = _candidate};
                                    };
                                } forEach (keys _recoveryAssets);

                                [_asset, _group] call _requeueAssetRequest;
                                _asset set ["managementState", "AWAITING_RECOVERY"];
                                _asset set ["status", "AWAITING_RECOVERY"];
                                _asset set ["recoveryReason", if (_bestRecoveryId isEqualTo "") then {"NO_AVAILABLE_RECOVERY_PLATFORM"} else {"RECOVERY_PLATFORM_ASSIGNED"}];
                                _asset set ["recoveryPointId", _repairPointId];
                                _assets set [_assetId, _asset];
                                if (_bestRecoveryId isEqualTo "") then {
                                    _stats set ["waitingRecoveryAsset", (_stats get "waitingRecoveryAsset") + 1];
                                } else {
                                    private _towGroup = _bestRecovery get "group";
                                    private _waypoint = [_towGroup, getPosATL _targetVehicle, "RECOVERY"] call rav_fnc_issueCombatSupportWaypoint;
                                    if (_waypoint >= 0) then {
                                        _bestRecovery set ["status", "APPROACHING"];
                                        _bestRecovery set ["targetAssetId", _assetId];
                                        _bestRecovery set ["targetVehicle", _targetVehicle];
                                        _bestRecovery set ["repairPointId", _repairPointId];
                                        _bestRecovery set ["assignedAt", _now];
                                        _bestRecovery set ["towMode", _targetMode];
                                        _bestRecovery set ["targetProfileSource", _targetProfile getOrDefault ["profileSource", "DEFAULT"]];
                                        private _profileRopeLength = _targetProfile getOrDefault ["ropeLength", -1];
                                        _bestRecovery set ["ropeLength", if (_profileRopeLength >= 4) then {_profileRopeLength} else {_bestRecovery getOrDefault ["ropeLength", 8]}];
                                        _bestRecovery set ["evacuatedCrew", []];
                                        _recoveryAssets set [_bestRecoveryId, _bestRecovery];
                                        (_bestRecovery get "vehicle") setVariable ["rav_vehicle_recovery_status", "APPROACHING", true];
                                        _towGroup setVariable ["rav_vehicle_recovery_status", "APPROACHING", true];
                                        _asset set ["managementState", "RECOVERY_APPROACHING"];
                                        _asset set ["status", "RECOVERY_APPROACHING"];
                                        _asset set ["recoveryAssetId", _bestRecoveryId];
                                        _asset set ["recoveryReason", "RECOVERY_PLATFORM_ENROUTE"];
                                        _assets set [_assetId, _asset];
                                        _stats set ["recoveryAssetsDispatched", (_stats get "recoveryAssetsDispatched") + 1];
                                        _stats set ["recoveryRequests", (_stats get "recoveryRequests") + 1];
                                        if (_targetMode isEqualTo "TRACKED_WINCH") then {
                                            _stats set ["trackedWinchDispatches", (_stats get "trackedWinchDispatches") + 1];
                                        };
                                        _newRecoveryBudget = _newRecoveryBudget - 1;
                                    } else {
                                        _bestRecovery set ["status", "AVAILABLE"];
                                        _recoveryAssets set [_bestRecoveryId, _bestRecovery];
                                        _stats set ["recoveryFailed", (_stats get "recoveryFailed") + 1];
                                    };
                                };
                            };
                        };
                    };
                    };
                };
            };
        };
        _assets set [_assetId, _asset];
    } forEach (keys _assets);
};

missionNamespace setVariable ["rav_combat_assets", _assets];
missionNamespace setVariable ["rav_combat_support_requests", _requests];
missionNamespace setVariable ["rav_vehicle_recovery_assets", _recoveryAssets];
missionNamespace setVariable ["rav_combat_asset_recovery_stats", _stats];
_stats
