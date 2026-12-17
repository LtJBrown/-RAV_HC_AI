/*
    RAV HC AI 3.0.0 physical supply-convoy state machine.
    QUEUED -> TO_SOURCE -> LOADING -> TO_DESTINATION -> UNLOADING -> COMPLETE.

    Stock is reserved at dispatch and credited at delivery. A phase timeout
    fails the record but deliberately retains its stock reservation and asset
    ownership until an operator performs physical recovery and reconciliation.
*/
if (!isServer) exitWith {0};

private _now = diag_tickTime;
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _timeoutValue = missionNamespace getVariable ["rav_supply_delivery_phase_timeout", 1800];
private _phaseTimeout = if (_timeoutValue isEqualType 0) then {(_timeoutValue max 60) min 21600} else {1800};
private _ordered = [];
{
    private _delivery = _deliveries get _x;
    if ((_delivery getOrDefault ["status", ""]) in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
        _ordered pushBack [-(_delivery getOrDefault ["priority", 0]), _x];
    };
} forEach (keys _deliveries);
_ordered sort true;

private _changes = 0;
{
    private _deliveryId = _x select 1;
    private _delivery = _deliveries get _deliveryId;
    private _status = _delivery getOrDefault ["status", ""];
    private _sourceId = _delivery getOrDefault ["sourcePointId", ""];
    private _destinationId = _delivery getOrDefault ["destinationPointId", ""];
    private _source = _points getOrDefault [_sourceId, createHashMap];
    private _destination = _points getOrDefault [_destinationId, createHashMap];
    private _assetId = _delivery getOrDefault ["assetId", ""];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
    private _crew = _asset getOrDefault ["crewGroup", grpNull];
    private _expiresAt = _delivery getOrDefault ["expiresAt", 0];
    private _phaseStartedAt = _delivery getOrDefault ["phaseStartedAt", -1];

    // Legacy in-progress records receive a fresh phase clock rather than being
    // timed out immediately from their original queue timestamp.
    if (_status in ["TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"] && {!(_phaseStartedAt isEqualType 0 && {_phaseStartedAt >= 0})}) then {
        _delivery set ["phaseStartedAt", _now];
    };

    if (_now >= _expiresAt && {_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE"]}) then {
        private _canRefund = true;
        if (_delivery getOrDefault ["stockReserved", false]) then {
            private _sourceStock = _source getOrDefault ["stock", createHashMap];
            if (count _source isEqualTo 0 ||
                {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} ||
                {!(_sourceStock isEqualType createHashMap)}) then {
                _canRefund = false;
            } else {
                private _category = _delivery getOrDefault ["category", ""];
                private _amount = _delivery getOrDefault ["amount", 0];
                private _existingStock = _sourceStock getOrDefault [_category, 0];
                if !(_existingStock isEqualType 0) then {
                    _canRefund = false;
                } else {
                    _sourceStock set [_category, _existingStock + _amount];
                    _source set ["stock", _sourceStock];
                    _source set ["lastStockUpdateAt", _now];
                    _points set [_sourceId, _source];
                    _delivery set ["stockReserved", false];
                };
            };
        };
        if (_canRefund) then {
            _delivery set ["status", "EXPIRED"];
            _delivery set ["failureCode", "DELIVERY_TTL_EXPIRED"];
            _delivery set ["failureReason", "Delivery expired before arrival at the source; reserved stock was returned when applicable"];
        } else {
            _delivery set ["status", "FAILED"];
            _delivery set ["failureCode", "EXPIRED_SOURCE_UNAVAILABLE"];
            _delivery set ["failureReason", "Delivery expired but reserved stock could not be returned; manual stock reconciliation required"];
            _delivery set ["stockReserved", true];
        };

        if (count _asset > 0 && {(_asset getOrDefault ["requestId", ""]) isEqualTo _deliveryId}) then {
            if (!isNull _crew && {local _crew}) then {
                private _pickupIndex = _delivery getOrDefault ["waypointIndex", -1];
                private _destinationIndex = _delivery getOrDefault ["destinationWaypointIndex", -1];
                if (_pickupIndex >= 0) then {deleteWaypoint [_crew, _pickupIndex]};
                if (_destinationIndex >= 0) then {deleteWaypoint [_crew, _destinationIndex]};
            };
            private _assetUsable = !isNull _vehicle && {alive _vehicle} && {local _vehicle};
            _asset set ["status", if (_assetUsable) then {"AVAILABLE"} else {"LOST"}];
            _asset set ["requestId", ""];
            _asset set ["waypointIndex", -1];
            _asset set ["destinationWaypointIndex", -1];
            _assets set [_assetId, _asset];
            if (_assetUsable) then {_vehicle setVariable ["rav_transport_status", "AVAILABLE", true]};
        };
        _changes = _changes + 1;
    } else {
        if ([_delivery, _now, _phaseTimeout] call rav_fnc_isSupplyDeliveryPhaseTimedOut) then {
            _delivery set ["status", "FAILED"];
            _delivery set ["failureCode", "PHASE_TIMEOUT"];
            _delivery set ["timedOutPhase", _status];
            _delivery set ["phaseTimedOutAt", _now];
            _delivery set ["failureReason", format ["Delivery phase %1 exceeded the %2-second limit; convoy recovery and stock reconciliation required", _status, _phaseTimeout]];
            _delivery set ["stockReserved", true];
            // Do not release the asset or refund stock here. The convoy may
            // still physically hold the cargo and must be inspected first.
            _changes = _changes + 1;
        } else {
            if (_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET"]) then {
                if (count _source isEqualTo 0 || {count _destination isEqualTo 0} ||
                    {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} ||
                    {(_destination getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) then {
                    _delivery set ["status", "POINT_UNAVAILABLE"];
                    _delivery set ["failureCode", "SUPPLY_POINT_UNAVAILABLE"];
                    _changes = _changes + 1;
                } else {
                    private _category = _delivery getOrDefault ["category", ""];
                    private _amount = _delivery getOrDefault ["amount", 0];
                    private _sourceStock = _source getOrDefault ["stock", createHashMap];
                    if !(_sourceStock isEqualType createHashMap) then {_sourceStock = createHashMap};
                    if ((_sourceStock getOrDefault [_category, 0]) < _amount) then {
                        _delivery set ["status", "WAITING_STOCK"];
                    } else {
                        private _bestId = "";
                        private _bestAsset = createHashMap;
                        private _bestScore = -1e10;
                        {
                            private _candidateId = _x;
                            private _candidate = _assets get _candidateId;
                            private _candidateVehicle = _candidate getOrDefault ["vehicle", objNull];
                            private _candidateCrew = _candidate getOrDefault ["crewGroup", grpNull];
                            if (
                                (_candidate getOrDefault ["status", ""]) isEqualTo "AVAILABLE" &&
                                {(_candidate getOrDefault ["side", sideUnknown]) isEqualTo (_delivery get "side")} &&
                                {(_candidate getOrDefault ["capacity", 0]) >= _amount} &&
                                {!isNull _candidateVehicle} && {alive _candidateVehicle} && {local _candidateVehicle} &&
                                {!isNull _candidateCrew} && {local _candidateCrew}
                            ) then {
                                private _score = (_candidate getOrDefault ["priority", 50]) - ((getPosATL _candidateVehicle) distance2D (_source get "position") / 1000);
                                if (_score > _bestScore) then {
                                    _bestScore = _score;
                                    _bestId = _candidateId;
                                    _bestAsset = _candidate;
                                };
                            };
                        } forEach (keys _assets);

                        if (_bestId isEqualTo "") then {
                            _delivery set ["status", "WAITING_ASSET"];
                        } else {
                            _sourceStock set [_category, (_sourceStock get _category) - _amount];
                            _source set ["stock", _sourceStock];
                            _source set ["lastStockUpdateAt", _now];
                            _points set [_sourceId, _source];
                            _vehicle = _bestAsset get "vehicle";
                            _crew = _bestAsset get "crewGroup";
                            private _waypoint = _crew addWaypoint [_source get "position", 0];
                            _waypoint setWaypointType "MOVE";
                            _waypoint setWaypointBehaviour "AWARE";
                            _waypoint setWaypointCombatMode "YELLOW";
                            _waypoint setWaypointSpeed "NORMAL";
                            _bestAsset set ["status", "SUPPLY_DELIVERY"];
                            _bestAsset set ["requestId", _deliveryId];
                            _bestAsset set ["waypointIndex", _waypoint select 1];
                            _bestAsset set ["destinationWaypointIndex", -1];
                            _assets set [_bestId, _bestAsset];
                            _delivery set ["assetId", _bestId];
                            _delivery set ["waypointIndex", _waypoint select 1];
                            _delivery set ["destinationWaypointIndex", -1];
                            _delivery set ["status", "TO_SOURCE"];
                            _delivery set ["phaseStartedAt", _now];
                            _delivery set ["stockReserved", true];
                            _vehicle setVariable ["rav_transport_status", "SUPPLY_TO_SOURCE", true];
                            _changes = _changes + 1;
                        };
                    };
                };
            } else {
                if (_status in ["TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
                    if (count _source isEqualTo 0 || {count _destination isEqualTo 0} ||
                        {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} ||
                        {(_destination getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) then {
                        _delivery set ["status", "FAILED"];
                        _delivery set ["failureCode", "SUPPLY_ENDPOINT_REMOVED"];
                        _delivery set ["failureReason", "A supply endpoint was removed or disabled; manual stock reconciliation required"];
                        _delivery set ["stockReserved", true];
                        _changes = _changes + 1;
                    } else {
                        if (isNull _vehicle || {!alive _vehicle} || {isNull _crew} || {!alive (leader _crew)}) then {
                            _delivery set ["status", "FAILED"];
                            _delivery set ["failureCode", "DELIVERY_ASSET_LOST"];
                            _delivery set ["failureReason", "Delivery vehicle or crew was lost; manual recovery and stock reconciliation required"];
                            _delivery set ["stockReserved", true];
                            _changes = _changes + 1;
                        } else {
                            if (!local _vehicle || {!local _crew}) then {
                                _delivery set ["status", "FAILED"];
                                _delivery set ["failureCode", "DELIVERY_LOCALITY_LOST"];
                                _delivery set ["failureReason", "Delivery vehicle or crew lost server locality; manual recovery and stock reconciliation required"];
                                _delivery set ["stockReserved", true];
                                _changes = _changes + 1;
                            } else {
                                switch (_status) do {
                                    case "TO_SOURCE": {
                                        if ((_vehicle distance2D (_source get "position")) <= 60) then {
                                            _delivery set ["status", "LOADING"];
                                            _delivery set ["phaseStartedAt", _now];
                                            _vehicle setVariable ["rav_transport_status", "SUPPLY_LOADING", true];
                                            _changes = _changes + 1;
                                        };
                                    };
                                    case "LOADING": {
                                        private _waypoint = _crew addWaypoint [_destination get "position", 0];
                                        _waypoint setWaypointType "MOVE";
                                        _waypoint setWaypointBehaviour "AWARE";
                                        _waypoint setWaypointCombatMode "YELLOW";
                                        _waypoint setWaypointSpeed "NORMAL";
                                        _delivery set ["destinationWaypointIndex", _waypoint select 1];
                                        _delivery set ["status", "TO_DESTINATION"];
                                        _delivery set ["phaseStartedAt", _now];
                                        _vehicle setVariable ["rav_transport_status", "SUPPLY_EN_ROUTE", true];
                                        _changes = _changes + 1;
                                    };
                                    case "TO_DESTINATION": {
                                        if ((_vehicle distance2D (_destination get "position")) <= 60) then {
                                            _delivery set ["status", "UNLOADING"];
                                            _delivery set ["phaseStartedAt", _now];
                                            _vehicle setVariable ["rav_transport_status", "SUPPLY_UNLOADING", true];
                                            _changes = _changes + 1;
                                        };
                                    };
                                    case "UNLOADING": {
                                        private _destinationStock = _destination getOrDefault ["stock", createHashMap];
                                        if !(_destinationStock isEqualType createHashMap) then {
                                            _delivery set ["status", "FAILED"];
                                            _delivery set ["failureCode", "DESTINATION_STOCK_INVALID"];
                                            _delivery set ["failureReason", "Destination stock record is invalid; reserved cargo requires manual reconciliation"];
                                            _delivery set ["stockReserved", true];
                                            _changes = _changes + 1;
                                        } else {
                                            private _category = _delivery get "category";
                                            _destinationStock set [_category, (_destinationStock getOrDefault [_category, 0]) + (_delivery get "amount")];
                                            _destination set ["stock", _destinationStock];
                                            _destination set ["lastStockUpdateAt", _now];
                                            _points set [_destinationId, _destination];
                                            _delivery set ["status", "COMPLETE"];
                                            _delivery set ["completedAt", _now];
                                            _delivery set ["stockReserved", false];
                                            _asset set ["status", "AVAILABLE"];
                                            _asset set ["requestId", ""];
                                            _asset set ["waypointIndex", -1];
                                            _asset set ["destinationWaypointIndex", -1];
                                            _assets set [_assetId, _asset];
                                            private _pickupIndex = _delivery getOrDefault ["waypointIndex", -1];
                                            private _destinationIndex = _delivery getOrDefault ["destinationWaypointIndex", -1];
                                            if (_pickupIndex >= 0) then {deleteWaypoint [_crew, _pickupIndex]};
                                            if (_destinationIndex >= 0) then {deleteWaypoint [_crew, _destinationIndex]};
                                            _vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
                                            _changes = _changes + 1;
                                        };
                                    };
                                };
                            };
                        };
                    };
                };
            };
        };
    };

    _delivery set ["updatedAt", _now];
    _deliveries set [_deliveryId, _delivery];
} forEach _ordered;

missionNamespace setVariable ["rav_supply_deliveries", _deliveries];
missionNamespace setVariable ["rav_supply_points", _points];
missionNamespace setVariable ["rav_transport_assets", _assets];
_changes
