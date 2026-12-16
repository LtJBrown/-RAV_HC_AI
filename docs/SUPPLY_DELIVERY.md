# Physical Supply Delivery

## Overview
Milestone 0.9 connects the stock ledger to the existing ground transport pool. A delivery moves a quantity from one registered supply point to another using an existing registered vehicle and its server-local crew. Stock is deducted when a vehicle is assigned and added to the destination only after arrival.

## Mission setup
Register both points with `rav_fnc_registerSupplyPoint`, and register an existing transport vehicle with `rav_fnc_registerTransport`. The vehicle registration capacity is treated as the maximum supply quantity for a delivery.

Example server-side initialization:

```sqf
private _sourceStock = createHashMapFromArray [["AMMO", 500], ["FUEL", 500], ["REPAIR", 200], ["MEDICAL", 100]];
private _forwardStock = createHashMapFromArray [["AMMO", 0], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]];
["MAIN_DEPOT", west, getMarkerPos "depotMarker", _sourceStock] call rav_fnc_registerSupplyPoint;
["FOB_ALPHA", west, getMarkerPos "fobMarker", _forwardStock] call rav_fnc_registerSupplyPoint;
[truck1, "SUPPLY", 1000, 75] call rav_fnc_registerTransport;
["DELIVERY_001", west, "MAIN_DEPOT", "FOB_ALPHA", "AMMO", 150, 80, 3600] call rav_fnc_requestSupplyDelivery;
```

Use unique delivery IDs. All calls must execute on the server. Positions registered on supply points are ATL positions.

## Delivery states
- `QUEUED`: waiting for sufficient source stock and a compatible vehicle.
- `WAITING_STOCK`: source stock is insufficient.
- `WAITING_ASSET`: no eligible transport asset is currently available.
- `TO_SOURCE`: vehicle is travelling to the source point.
- `LOADING`: vehicle has arrived; the next commander cycle begins the outbound leg.
- `TO_DESTINATION`: vehicle is travelling to the destination point.
- `UNLOADING`: vehicle has arrived; destination inventory is credited on the next commander cycle.
- `COMPLETE`: inventory transfer completed and vehicle returned to the available pool.
- `EXPIRED`, `POINT_UNAVAILABLE`, `FAILED`: terminal or intervention states.

Inspect `missionNamespace getVariable ["rav_supply_deliveries", createHashMap]` for request records. The delivery processor runs automatically in the commander cycle.

## Recovery and safety
A vehicle or crew locality loss after dispatch marks the delivery `FAILED`. The stock remains reserved and is not automatically refunded, because the vehicle may have been destroyed, captured, or still carrying the shipment. Mission logic must reconcile the inventory and recover or release the asset. Do not manually release a supply vehicle while its delivery is active unless the mission has handled its cargo and stock record.

The current loading/unloading steps are logical stock-ledger transitions, not physical cargo simulation. This module does not spawn, teleport, or automatically service units/vehicles.
