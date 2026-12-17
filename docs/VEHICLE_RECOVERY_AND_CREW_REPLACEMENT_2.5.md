# Vehicle Recovery and Crew Replacement — RAV_HC_AI 2.5.0

## Overview

Milestone 2.5.0 adds server-managed recovery for damaged or immobilized registered combat vehicles. Recovery platforms tow eligible vehicles to same-side stocked repair points. The existing 2.4.0 asset manager then repairs, refuels, rearms, and treats the asset using supply-point inventory. Surviving evacuated crew are restored first; vacant crew seats can be filled from registered reinforcement reserves. The asset is returned to `AVAILABLE` only after the crew and platform readiness checks pass.

No vehicle, crew member, ammunition, fuel, or repair stock is created by this feature.

## Registering recovery vehicles

Recovery vehicles must be existing, server-local AI-driven land vehicles with a living AI driver. The recovery platform must use `CarX` or `TankX` simulation, have at least 15% fuel, be mobile, and have less than 75% damage. The driver group cannot contain players or already be registered as a combat asset, reserve, or transport crew.

```sqf
["wrecker_1", wreckerVehicle, 60, 8] call rav_fnc_registerVehicleRecoveryAsset;
```

Arguments are recovery ID, vehicle object, priority (0–100), and rope length (4–20 metres). Up to 16 recovery platforms may be registered. A recovery platform is not considered available while approaching, towing, or awaiting tow detachment.

An idle platform can be removed with:

```sqf
["wrecker_1"] call rav_fnc_unregisterVehicleRecoveryAsset;
```

## Crew replacement reserves

Register existing AI reserve groups using the established reinforcement API. The crew helper considers reserves with role `CREW`, `ARMOR_CREW`, `TANK_CREW`, or a role matching the combat asset. Higher-priority reserve groups are used first.

```sqf
["armor_crew_reserve_west", crewReserveGroup, west, "ARMOR_CREW", 70] call rav_fnc_registerReserve;
```

The helper first recovers living original driver, gunner, commander, and turret crew evacuated into the recovery vehicle, then uses reserve members for empty crew seats. The registration step stores the original vehicle-crew roster, so mechanized cargo passengers are dismounted with the unit but are not promoted into vehicle-crew seats. Reserve units are transferred into the combat asset group and moved into the required seats. Empty reserve groups are marked `DEPLETED`; partially used reserve groups return to `AVAILABLE`.

If there are not enough suitable AI crew members, the asset remains `AWAITING_CREW` and is not eligible for allocation. The helper retries on subsequent commander cycles. Dead crew are never recreated.

## Repair points and recovery rules

The recovery manager selects the nearest active same-side supply point with at least one `REPAIR` stock unit. After delivery, the existing asset manager applies only the stocked service categories the asset needs. Each successful service action consumes one unit of that category. A point that has no fuel, ammunition, or medical stock cannot provide those services.

The normal return sequence is:

`RECOVERY_APPROACHING` → `RECOVERY_TOWING` → `RETURNING_TO_SERVICE` → `AWAITING_CREW` (when crew are still missing) → `AVAILABLE`.

A support request is requeued when its asset withdraws, allowing the normal support allocator to select a different available asset while the damaged vehicle is recovered.

## Native towing compatibility

Arma 3 native `setTowParent` supports a `CarX` vehicle as the towed target. A `CarX` or `TankX` platform may tow it. Native towing does not support a `TankX`, aircraft, or boat as the towed target. The manager therefore uses native towing only for `CarX` targets. Other simulations are marked `AWAITING_EXTERNAL_RECOVERY` unless a mission-specific handler is installed. <https://wiki.arma3.io/commands/setTowParent.html>

The tow uses `ropeCreate`, `setTowParent`, `getTowParent`, and rope destruction/detachment checks. Living AI crew are moved into available cargo positions of the recovery platform before attachment. Player-occupied or non-local crew are not forcibly moved; recovery waits or flags the asset for external handling. <https://wiki.arma3.io/commands/ropeCreate.html> <https://a3ref.github.io/commands/fullCrew.html>

## Custom recovery handler

Mission frameworks may implement their own towing or recovery for unsupported simulations. The callback receives:

`[_assetId, _assetRecord, _targetVehicle, _repairPointId, _repairPointRecord]`

It must perform the physical recovery itself and return `true` only when the target vehicle has actually reached the designated repair point. It may instead return a HashMap containing `["complete", true]`. Returning `false` keeps the asset in `AWAITING_EXTERNAL_RECOVERY` and the callback may be retried on later commander cycles.

```sqf
missionNamespace setVariable ["rav_vehicle_recovery_custom_handler", {
    params ["_assetId", "_asset", "_vehicle", "_repairPointId", "_repairPoint"];
    // Run mission-specific sling-load, ACE recovery, or scripted recovery logic.
    // Return true only after the vehicle is physically at _repairPoint.
    false
}];
```

## Mission controls

All settings are optional; the defaults are shown below.

```sqf
missionNamespace setVariable ["rav_combat_asset_recovery_enabled", true];
missionNamespace setVariable ["rav_combat_asset_recovery_damage_threshold", 0.75];
missionNamespace setVariable ["rav_combat_asset_recovery_attach_distance", 20];
missionNamespace setVariable ["rav_combat_asset_recovery_arrival_distance", 25];
missionNamespace setVariable ["rav_combat_asset_recovery_timeout", 1800];
```

The damage threshold is clamped to 0.50–0.99, attach distance to 8–40 metres, arrival distance to 15–28 metres, and timeout to 120–7200 seconds. A timeout reissues the recovery route; a failed native tow returns surviving evacuated crew to foot near their original vehicle and makes the recovery platform available only after tow-detachment cleanup succeeds.

## Validation and limitations

`tests/combat_asset_recovery_smoke.sqf` checks invalid registration/removal, invalid crew restoration, and the empty recovery-manager statistics contract without creating objects or issuing live tow orders. It does not test actual physics, AI driving, rope stability, multiplayer locality migration, or the mission-specific custom handler. Build and dedicated-server runtime testing with the mission's actual vehicle mods is still required.
