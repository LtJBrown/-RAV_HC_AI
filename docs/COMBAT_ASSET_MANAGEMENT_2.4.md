# Combat Asset Management — 2.4.0

RAV 2.4.0 adds server-side condition monitoring and inventory-backed service returns for registered combat-support assets.

## Managed condition

The commander snapshots the original registered personnel roster and tracks its surviving members, casualty count, and casualty ratio. A living unit that later leaves the group is not counted as a casualty. RAV checks registered assets both while they are available and while assigned to a support request. It checks the selected local vehicle for fuel, damage, and loaded ammunition, and checks living group members for injuries. An idle asset can be withdrawn before it receives its next assignment.

Default withdrawal thresholds are:

- Fuel at or below `rav_combat_asset_rtb_fuel_threshold` (default `0.25`).
- Vehicle damage at or above `rav_combat_asset_rtb_damage_threshold` (default `0.45`).
- Role-compatible ammunition at or below the asset's configured ammunition reserve (or the role default), when the platform has a configured weapon.
- At least one living group member with damage of `0.15` or greater, which requests medical service.
- Casualty ratio at or above `rav_combat_asset_casualty_reinforcement_ratio` (default `0.40`), which flags the asset as needing reinforcement.

Set `rav_combat_asset_management_enabled` to `false` to stop initiating automatic service returns. An in-progress service return continues to be managed so it is not abandoned mid-route. Casualty tracking continues while disabled; an idle asset over the casualty threshold is still marked `NEEDS_REINFORCEMENT` and withheld from allocation.

## Supply-point integration

Service uses existing `rav_supply_points` and `rav_fnc_serviceAtSupplyPoint`. Supply points must be registered for the asset's side and stocked with the required `FUEL`, `REPAIR`, `AMMO`, or `MEDICAL` inventory. RAV routes the asset group to the best stocked point by category coverage and distance, then invokes the existing service API within 30 metres. Each successful category consumes one stock unit. When multiple categories are required, the vehicle and group must both be within the service radius before actions are attempted. Assets wait safely when no stocked point is available; RAV does not create supplies or silently repair/refuel/rearm them.

`REPAIR` and `FUEL` act on the selected combat vehicle. `AMMO` uses the existing service API's vehicle-ammunition refill. `MEDICAL` heals living group members; it does not revive or respawn dead personnel.

## Reassignment and losses

When a service return starts, RAV removes that asset from the support request and immediately puts the request back into `QUEUED`. The regular support allocator can assign the mission to another eligible asset while the original asset returns to service. After servicing, RAV restores the original group's waypoint/posture and returns that asset to `AVAILABLE`, unless casualty attrition requires reinforcement.

If casualty attrition exceeds the configured ratio, the serviced asset is marked `NEEDS_REINFORCEMENT` and is excluded from normal allocation. The associated support request is still requeued for another asset. RAV records casualties but never creates replacement personnel. A mission script or mission system must replenish personnel, then call `rav_fnc_unregisterCombatAsset` followed by `rav_fnc_registerCombatAsset` with the same ID to establish a fresh personnel baseline and return that asset to the pool.

Destroyed groups and required vehicles are marked `LOST`; existing support failure/release handling is used. Locality is respected: service waypoints and service actions are only issued when the group/target is server-local. If locality moves away, RAV waits and retries.

## Mission setup

Continue registering supply points and combat assets using the existing APIs. Example:

```sqf
["WEST_MAIN", west, [4200, 5100, 0], createHashMapFromArray [
    ["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]
]] call rav_fnc_registerSupplyPoint;

["WEST_TANK_01", group westTank1, "ARMOR", 70, 2500, 5] call rav_fnc_registerCombatAsset;
```

Optional tuning:

```sqf
missionNamespace setVariable ["rav_combat_asset_management_enabled", true];
missionNamespace setVariable ["rav_combat_asset_rtb_fuel_threshold", 0.25];
missionNamespace setVariable ["rav_combat_asset_rtb_damage_threshold", 0.45];
missionNamespace setVariable ["rav_combat_asset_casualty_reinforcement_ratio", 0.40];
```

Telemetry is available at `missionNamespace getVariable "rav_combat_asset_management_stats"` and each asset record includes `livingPersonnel`, `casualties`, `casualtyRatio`, `lastReadiness`, and `managementState`.

## Scope and limits

- Existing supply-point servicing remains the authority for stock and actual service effects.
- No autonomous repair vehicles, medevac, vehicle recovery, crew respawn, or transport dispatch is created by this milestone.
- Return travel uses the registered supply-point position and a standard RAV support waypoint; this version does not calculate a dedicated service convoy route.
- Arma 3 runtime and Addon Builder compilation still require mission-side testing.
