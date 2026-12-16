/*
    Explicitly reconcile a failed physical supply delivery.
    [_deliveryId, "RETURN_TO_SOURCE"] call rav_fnc_reconcileSupplyDelivery;
    [_deliveryId, "MARK_LOST"] call rav_fnc_reconcileSupplyDelivery;

    RETURN_TO_SOURCE credits the original source point only when it still exists
    and is active. MARK_LOST closes the reservation without refunding stock.
    This function never assumes that a failed convoy's cargo survived.
*/
if (!isServer) exitWith {false};
params [
    ["_deliveryId", "", [""]],
    ["_action", "", [""]]
];
_action = toUpper _action;
if (_deliveryId isEqualTo "" || {!(_action in ["RETURN_TO_SOURCE", "MARK_LOST"])}) exitWith {false};

private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _delivery = _deliveries getOrDefault [_deliveryId, createHashMap];
if (count _delivery isEqualTo 0 || {(_delivery getOrDefault ["status", ""]) isNotEqualTo "FAILED"}) exitWith {false};

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _stockReserved = _delivery getOrDefault ["stockReserved", false];
private _sourceId = _delivery getOrDefault ["sourcePointId", ""];
private _category = _delivery getOrDefault ["category", ""];
private _amount = _delivery getOrDefault ["amount", 0];

private _source = _points getOrDefault [_sourceId, createHashMap];
if (_action isEqualTo "RETURN_TO_SOURCE" && {_stockReserved} && {
    count _source isEqualTo 0 ||
    {(_source getOrDefault ["status", ""]) isNotEqualTo "ACTIVE"} ||
    {(_source getOrDefault ["side", sideUnknown]) isNotEqualTo (_delivery get "side")}
}) exitWith {false};

if (_action isEqualTo "RETURN_TO_SOURCE") then {
    if (_stockReserved) then {
        private _stock = _source get "stock";
        _stock set [_category, (_stock getOrDefault [_category, 0]) + _amount];
        _source set ["stock", _stock];
        _source set ["lastStockUpdateAt", diag_tickTime];
        _points set [_sourceId, _source];
        missionNamespace setVariable ["rav_supply_points", _points];
    };
    _delivery set ["status", "RECOVERED"];
    _delivery set ["reconciliation", "STOCK_RETURNED_TO_SOURCE"];
} else {
    _delivery set ["status", "STOCK_LOST"];
    _delivery set ["reconciliation", "RESERVED_STOCK_WRITTEN_OFF"];
};

_delivery set ["stockReserved", false];
_delivery set ["reconciledAt", diag_tickTime];
_deliveries set [_deliveryId, _delivery];
missionNamespace setVariable ["rav_supply_deliveries", _deliveries];

// Release only the asset still owned by this delivery; never disturb another task.
private _assetId = _delivery getOrDefault ["assetId", ""];
private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _asset = _assets getOrDefault [_assetId, createHashMap];
if (count _asset > 0 && {(_asset getOrDefault ["requestId", ""]) isEqualTo _deliveryId}) then {
    private _crew = _asset getOrDefault ["crewGroup", grpNull];
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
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
    missionNamespace setVariable ["rav_transport_assets", _assets];
};
true
