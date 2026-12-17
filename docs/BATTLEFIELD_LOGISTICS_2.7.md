# Battlefield Logistics Automation — RAV_HC_AI 2.7.0

## Scope

2.7.0 adds an automated supply-network manager and a read-only readiness report. It builds on the existing supply-point inventory, physical delivery convoy, transport registration, and commander cycle. It does not replace those systems.

## What it does

- Periodically evaluates active supply points by side.
- Supports point roles `DEFAULT`, `FOB`, `FORWARD`, and `DEPOT` through the optional `role` field on a registered supply-point record.
- Uses configurable category stock targets for `AMMO`, `FUEL`, `REPAIR`, and `MEDICAL`.
- Detects low stock at forward points and searches for a same-side source with stock above its own reserve target.
- Queues a physical delivery through `rav_fnc_requestSupplyDelivery`; the existing delivery processor selects an already registered transport asset and moves the shipment through its normal state machine.
- Prevents duplicate active deliveries for the same destination/category.
- Publishes point-level low-stock categories and queued/in-transit/failed delivery counts in `rav_supply_readiness_report`.

## Mission setup

Register supply points using the existing API. After registration, optionally assign each point a role:

```sqf
["MAIN_DEPOT", west, getPosATL depotObject, createHashMapFromArray [
    ["AMMO", 100], ["FUEL", 100], ["REPAIR", 80], ["MEDICAL", 50]
]] call rav_fnc_registerSupplyPoint;

["FORWARD_FOB", west, getPosATL fobObject, createHashMapFromArray [
    ["AMMO", 2], ["FUEL", 2], ["REPAIR", 1], ["MEDICAL", 1]
]] call rav_fnc_registerSupplyPoint;

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
(_points get "MAIN_DEPOT") set ["role", "DEPOT"];
(_points get "FORWARD_FOB") set ["role", "FOB"];
missionNamespace setVariable ["rav_supply_points", _points];
```

Register existing transport assets using the project's current transport registration API. No convoy vehicle or crew is spawned by this feature.

## Controls

```sqf
missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_interval", 60];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];
missionNamespace setVariable ["rav_supply_network_delivery_ttl", 7200];
missionNamespace setVariable ["rav_supply_network_min_source_surplus", 1];

missionNamespace setVariable ["rav_supply_network_target_stock", createHashMapFromArray [
    ["DEFAULT", createHashMapFromArray [["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]]],
    ["FOB", createHashMapFromArray [["AMMO", 12], ["FUEL", 10], ["REPAIR", 6], ["MEDICAL", 8]]],
    ["FORWARD", createHashMapFromArray [["AMMO", 6], ["FUEL", 6], ["REPAIR", 4], ["MEDICAL", 4]]],
    ["DEPOT", createHashMapFromArray [["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]]]
]];
```

The manager runs from the commander cycle. `rav_supply_network_resupply_fraction` is the shortage trigger fraction of a point's target stock; once below that threshold, the manager requests enough to refill toward the full target, limited by source surplus.

## Reporting API

```sqf
private _report = call rav_fnc_getSupplyReadinessReport;
private _networkStats = missionNamespace getVariable ["rav_supply_network_stats", createHashMap];
```

The report includes `activePoints`, `criticalPoints`, `lowCategories`, `deliveriesQueued`, `deliveriesInTransit`, `deliveriesFailed`, and a `points` HashMap keyed by supply-point ID. Each point row contains side, role, stock, low categories, and position.

## Safety and logistics rules

- Stock is transferred only from real registered inventory; the manager never creates stock.
- Source and destination must be active and belong to the same side.
- Existing transport assets must be registered and available through the existing delivery processor.
- The manager never teleports vehicles, personnel, or cargo.
- Existing delivery expiry and explicit failed-delivery reconciliation rules remain authoritative.
- This milestone automates depot-to-forward-point resupply only. It does not directly refuel/rearm/repair a vehicle outside the existing service-at-supply-point workflow.

## Validation caveat

Static source/config checks and patch integrity only. No Arma Addon Builder compilation, dedicated-server simulation, convoy pathfinding, multiplayer locality, or live inventory transfer test was performed.
