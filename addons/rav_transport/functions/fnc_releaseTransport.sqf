/*
    Manually release a failed/active passenger-transport asset after mission-side recovery.
    Refuses release while any living passenger from its assigned request remains aboard.
    Supply-delivery assets must be reconciled through rav_fnc_reconcileSupplyDelivery.
    [_vehicle] call rav_fnc_releaseTransport
*/
if (!isServer) exitWith {false};
params [["_vehicle", objNull, [objNull]]];
if (isNull _vehicle || {!local _vehicle}) exitWith {false};
private _assetId = netId _vehicle;
if (_assetId isEqualTo "") then {_assetId = str _vehicle};
private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _asset = _assets getOrDefault [_assetId, createHashMap];
if (count _asset isEqualTo 0) exitWith {false};

// A supply convoy has a separate stock reservation and reconciliation contract.
// Do not let the passenger-transport release API silently orphan that record.
if ((_asset getOrDefault ["status", ""]) isEqualTo "SUPPLY_DELIVERY") exitWith {false};
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _supplyDeliveryOwnsAsset = (keys _deliveries) findIf {
    private _delivery = _deliveries get _x;
    (_delivery getOrDefault ["assetId", ""]) isEqualTo _assetId &&
    {(_delivery getOrDefault ["status", ""]) isEqualTo "FAILED"} &&
    {_delivery getOrDefault ["stockReserved", false]}
};
if (_supplyDeliveryOwnsAsset >= 0) exitWith {false};

private _requestId = _asset getOrDefault ["requestId", ""];
private _requests = missionNamespace getVariable ["rav_transport_requests", createHashMap];
private _request = _requests getOrDefault [_requestId, createHashMap];
private _passengerStillAboard = false;
if (count _request > 0) then {
    private _groups = _request getOrDefault ["groups", []];
    _passengerStillAboard = (_groups findIf {
        {alive _x && {vehicle _x isEqualTo _vehicle}} count units _x > 0
    }) >= 0;
    if !((_request getOrDefault ["status", ""]) in ["COMPLETE", "FAILED", "EXPIRED"]) then {
        _request set ["status", "FAILED"];
        _request set ["failureReason", "Transport asset manually released by mission logic"];
        _requests set [_requestId, _request];
    };
};
if (_passengerStillAboard) exitWith {false};
private _crewGroup = _asset getOrDefault ["crewGroup", grpNull];
if (!isNull _crewGroup && {local _crewGroup}) then {
    private _destinationWp = _asset getOrDefault ["destinationWaypointIndex", -1];
    private _pickupWp = _asset getOrDefault ["waypointIndex", -1];
    if (_destinationWp >= 0) then {deleteWaypoint [_crewGroup, _destinationWp]};
    if (_pickupWp >= 0) then {deleteWaypoint [_crewGroup, _pickupWp]};
};
_asset set ["status", "AVAILABLE"];
_asset set ["requestId", ""];
_asset set ["waypointIndex", -1];
_asset set ["destinationWaypointIndex", -1];
_assets set [_assetId, _asset];
_vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
missionNamespace setVariable ["rav_transport_assets", _assets];
missionNamespace setVariable ["rav_transport_requests", _requests];
true
