/*
    Unregister an existing transport vehicle.
    Active passenger transports and supply-delivery-owned vehicles cannot be
    removed from the registry until their owning task has been reconciled.
    [_vehicle] call rav_fnc_unregisterTransport
*/
if (!isServer) exitWith {false};
params [["_vehicle", objNull, [objNull]]];
if (isNull _vehicle) exitWith {false};
private _id = netId _vehicle;
if (_id isEqualTo "") then {_id = str _vehicle};
private _pool = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _record = _pool getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0) exitWith {false};

private _status = _record getOrDefault ["status", "AVAILABLE"];
if (_status in ["ASSIGNED", "SUPPLY_DELIVERY"]) exitWith {false};

// A failed supply convoy may still own reserved stock and this vehicle. Keep
// the registry link until rav_fnc_reconcileSupplyDelivery closes that record.
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _supplyDeliveryOwnsAsset = (keys _deliveries) findIf {
    private _delivery = _deliveries get _x;
    (_delivery getOrDefault ["assetId", ""]) isEqualTo _id &&
    {(_delivery getOrDefault ["status", ""]) isEqualTo "FAILED"} &&
    {_delivery getOrDefault ["stockReserved", false]}
};
if (_supplyDeliveryOwnsAsset >= 0) exitWith {false};

_pool deleteAt _id;
_vehicle setVariable ["rav_transport_registered", false, true];
_vehicle setVariable ["rav_transport_status", "UNREGISTERED", true];
missionNamespace setVariable ["rav_transport_assets", _pool];
true
