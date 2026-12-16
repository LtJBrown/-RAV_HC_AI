/*
    Physical supply convoy state machine.
    QUEUED -> TO_SOURCE -> LOADING -> TO_DESTINATION -> UNLOADING -> COMPLETE.
    Stock is reserved at dispatch and credited to the destination only on arrival.
    Uses registered server-local transport vehicles and crews; mission authors own recovery.
*/
if (!isServer) exitWith {0};
private _now = diag_tickTime;
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _ordered = [];
{
    private _d = _deliveries get _x;
    if ((_d getOrDefault ["status", ""]) in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
        _ordered pushBack [-(_d getOrDefault ["priority", 0]), _x];
    };
} forEach (keys _deliveries);
_ordered sort true;
private _changes = 0;
{
    private _deliveryId = _x select 1;
    private _d = _deliveries get _deliveryId;
    private _status = _d get "status";
    private _sourceId = _d get "sourcePointId";
    private _destinationId = _d get "destinationPointId";
    private _source = _points getOrDefault [_sourceId, createHashMap];
    private _destination = _points getOrDefault [_destinationId, createHashMap];
    private _assetId = _d getOrDefault ["assetId", ""];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
    private _crew = _asset getOrDefault ["crewGroup", grpNull];

    if (_now >= (_d getOrDefault ["expiresAt", 0]) && {_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE"]}) then {
        private _canRefund = true;
        if (_d getOrDefault ["stockReserved", false]) then {
            if (count _source isEqualTo 0 || {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) then {
                _canRefund = false;
            } else {
                private _stock = _source get "stock";
                private _category = _d get "category";
                _stock set [_category, (_stock getOrDefault [_category, 0]) + (_d get "amount")];
                _source set ["stock", _stock];
                _source set ["lastStockUpdateAt", _now];
                _points set [_sourceId, _source];
                _d set ["stockReserved", false];
            };
        };
        _d set ["status", if (_canRefund) then {"EXPIRED"} else {"FAILED"}];
        _d set ["failureReason", if (_canRefund) then {"Delivery expired before loading; reserved stock was returned"} else {"Delivery expired but source point is unavailable; reconcile reserved stock manually"}];
        if (count _asset > 0 && {!isNull _vehicle} && {(_asset getOrDefault ["requestId", ""]) isEqualTo _deliveryId}) then {
            _asset set ["status", "AVAILABLE"];
            _asset set ["requestId", ""];
            _asset set ["waypointIndex", -1];
            _assets set [_assetId, _asset];
            _vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
            if (!isNull _crew && {local _crew}) then {
                private _wpIndex = _d getOrDefault ["waypointIndex", -1];
                if (_wpIndex >= 0) then {deleteWaypoint [_crew, _wpIndex]};
            };
        };
        _changes = _changes + 1;
    } else {
        if (_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET"]) then {
            if (count _source isEqualTo 0 || {count _destination isEqualTo 0} || {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} || {(_destination getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) then {
                _d set ["status", "POINT_UNAVAILABLE"];
                _changes = _changes + 1;
            } else {
                private _category = _d get "category";
                private _amount = _d get "amount";
                private _sourceStock = _source get "stock";
                if ((_sourceStock getOrDefault [_category, 0]) < _amount) then {
                    _d set ["status", "WAITING_STOCK"];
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
                            {(_candidate getOrDefault ["side", sideUnknown]) isEqualTo (_d get "side")} &&
                            {(_candidate getOrDefault ["capacity", 0]) >= _amount} &&
                            {!isNull _candidateVehicle} && {alive _candidateVehicle} && {local _candidateVehicle} &&
                            {!isNull _candidateCrew} && {local _candidateCrew}
                        ) then {
                            private _score = (_candidate getOrDefault ["priority", 50]) - ((getPosATL _candidateVehicle) distance2D (_source get "position") / 1000);
                            if (_score > _bestScore) then {_bestScore = _score; _bestId = _candidateId; _bestAsset = _candidate};
                        };
                    } forEach (keys _assets);
                    if (_bestId isEqualTo "") then {
                        _d set ["status", "WAITING_ASSET"];
                    } else {
                        _sourceStock set [_category, (_sourceStock get _category) - _amount];
                        _source set ["stock", _sourceStock];
                        _source set ["lastStockUpdateAt", _now];
                        _points set [_sourceId, _source];
                        _vehicle = _bestAsset get "vehicle";
                        _crew = _bestAsset get "crewGroup";
                        private _wp = _crew addWaypoint [_source get "position", 0];
                        _wp setWaypointType "MOVE";
                        _wp setWaypointBehaviour "AWARE";
                        _wp setWaypointCombatMode "YELLOW";
                        _wp setWaypointSpeed "NORMAL";
                        _bestAsset set ["status", "SUPPLY_DELIVERY"];
                        _bestAsset set ["requestId", _deliveryId];
                        _bestAsset set ["waypointIndex", _wp select 1];
                        _assets set [_bestId, _bestAsset];
                        _d set ["assetId", _bestId];
                        _d set ["waypointIndex", _wp select 1];
                        _d set ["status", "TO_SOURCE"];
                        _d set ["stockReserved", true];
                        _vehicle setVariable ["rav_transport_status", "SUPPLY_TO_SOURCE", true];
                        _changes = _changes + 1;
                    };
                };
            };
        } else {
            if (_status in ["TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
                if (count _source isEqualTo 0 || {count _destination isEqualTo 0} || {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} || {(_destination getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"}) then {
                    _d set ["status", "FAILED"];
                    _d set ["failureReason", "A supply endpoint was removed or disabled; manual stock reconciliation required"];
                    _changes = _changes + 1;
                } else {
                if (isNull _vehicle || {!alive _vehicle} || {!local _vehicle} || {isNull _crew} || {!local _crew}) then {
                    _d set ["status", "FAILED"];
                    _d set ["failureReason", "Delivery vehicle or crew lost locality; manual recovery and stock reconciliation required"];
                    _d set ["stockReserved", true];
                    _changes = _changes + 1;
                } else {
                    if (_status isEqualTo "TO_SOURCE" && {(_vehicle distance2D (_source get "position")) <= 60}) then {
                        _d set ["status", "LOADING"];
                        _d set ["phaseStartedAt", _now];
                        _vehicle setVariable ["rav_transport_status", "SUPPLY_LOADING", true];
                        _changes = _changes + 1;
                    } else {
                        if (_status isEqualTo "LOADING") then {
                            private _wp = _crew addWaypoint [_destination get "position", 0];
                            _wp setWaypointType "MOVE";
                            _wp setWaypointBehaviour "AWARE";
                            _wp setWaypointCombatMode "YELLOW";
                            _wp setWaypointSpeed "NORMAL";
                            _d set ["destinationWaypointIndex", _wp select 1];
                            _d set ["status", "TO_DESTINATION"];
                            _vehicle setVariable ["rav_transport_status", "SUPPLY_EN_ROUTE", true];
                            _changes = _changes + 1;
                        } else {
                            if (_status isEqualTo "TO_DESTINATION" && {(_vehicle distance2D (_destination get "position")) <= 60}) then {
                                _d set ["status", "UNLOADING"];
                                _d set ["phaseStartedAt", _now];
                                _vehicle setVariable ["rav_transport_status", "SUPPLY_UNLOADING", true];
                                _changes = _changes + 1;
                            } else {
                                if (_status isEqualTo "UNLOADING") then {
                                    private _destinationStock = _destination get "stock";
                                    private _category = _d get "category";
                                    _destinationStock set [_category, (_destinationStock getOrDefault [_category, 0]) + (_d get "amount")];
                                    _destination set ["stock", _destinationStock];
                                    _destination set ["lastStockUpdateAt", _now];
                                    _points set [_destinationId, _destination];
                                    _d set ["status", "COMPLETE"];
                                    _d set ["completedAt", _now];
                                    _d set ["stockReserved", false];
                                    _asset set ["status", "AVAILABLE"];
                                    _asset set ["requestId", ""];
                                    _asset set ["waypointIndex", -1];
                                    _asset set ["destinationWaypointIndex", -1];
                                    _assets set [_assetId, _asset];
                                    private _wpIndex = _d getOrDefault ["waypointIndex", -1];
                                    private _destWpIndex = _d getOrDefault ["destinationWaypointIndex", -1];
                                    if (_wpIndex >= 0) then {deleteWaypoint [_crew, _wpIndex]};
                                    if (_destWpIndex >= 0) then {deleteWaypoint [_crew, _destWpIndex]};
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
    _d set ["updatedAt", _now];
    _deliveries set [_deliveryId, _d];
} forEach _ordered;
missionNamespace setVariable ["rav_supply_deliveries", _deliveries];
missionNamespace setVariable ["rav_supply_points", _points];
missionNamespace setVariable ["rav_transport_assets", _assets];
_changes
