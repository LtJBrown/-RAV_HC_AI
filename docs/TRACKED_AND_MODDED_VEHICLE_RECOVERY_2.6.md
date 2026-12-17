# Tracked and Modded Vehicle Recovery — RAV_HC_AI 2.6.0

## Overview

Milestone 2.6.0 extends the 2.5.0 recovery manager with tracked-vehicle recovery and a mission-configurable compatibility layer. Native `setTowParent` remains reserved for `CarX` targets. `TankX` targets use a rope-only tracked winch path: RAV creates and validates a PhysX rope, but deliberately does not call `setTowParent` on the tank. Recovery vehicles may use CarX or TankX simulation by default.

The existing asset service, crew evacuation/replacement, and `AVAILABLE` return checks remain in effect after delivery to the repair point.

## Native compatibility rules

- `CarX` target: `CAR_TOW`, using rope creation plus native `setTowParent` / `getTowParent` verification.
- `TankX` target: `TRACKED_WINCH`, using `ropeCreate` and rope-owner validation only. Native tow-parent commands are never issued against the tracked target.
- `CarX` or `TankX` recovery platform: eligible by default, provided it has a local AI driver, mobility, fuel, and damage within registration limits.
- Unknown/custom simulation: no assumed physical behavior. Configure a profile and/or use a mission recovery callback; otherwise RAV marks the target `AWAITING_EXTERNAL_RECOVERY`.

The tracked path uses the normal recovery waypoint at `LIMITED` speed. Rope-only towing does not get the native tow-parent steering/brake behavior and may behave differently between vehicle mods. Rope and tracked-vehicle physics must be tested on the mission's actual mod set before production use.

## Modded vehicle profiles

RAV reads the resolved `CfgVehicles >> <class> >> simulation` value. Modded subclasses inheriting `CarX` or `TankX` are therefore recognized without an explicit profile. For custom simulation classes, mission makers can define class-specific or simulation-wide profiles in `initServer.sqf`:

```sqf
missionNamespace setVariable ["rav_vehicle_recovery_profiles", createHashMapFromArray [
    ["my_mod_tracked_vehicle", createHashMapFromArray [
        ["targetMode", "TRACKED_WINCH"],
        ["platformEligible", false],
        ["ropeLength", 14]
    ]],
    ["my_mod_recovery_wrecker", createHashMapFromArray [
        ["platformEligible", true]
    ]],
    ["simulation:mycustomsimulation", createHashMapFromArray [
        ["targetMode", "CUSTOM_HANDLER"]
    ]]
]]];
```

The exact vehicle classname key takes precedence over `simulation:<lowercase-simulation>`. Supported `targetMode` values are:

- `CAR_TOW`: native tow-parent path; accepted only when the resolved simulation is `CarX`.
- `TRACKED_WINCH`: rope-only winch path; suitable for TankX and explicitly configured custom vehicles that have compatible rope/PhysX behavior.
- `CUSTOM_HANDLER`: call a mission-defined handler.
- `EXTERNAL`: disable automatic recovery for that target.

`platformEligible = true` opts a nonstandard-simulation recovery vehicle into the recovery pool. This is an explicit compatibility assertion by the mission maker; the vehicle must still support rope attachment and act as a valid rope transport. Failed rope creation is reported as a recovery failure and does not teleport the target.

A class profile can carry its own handler code:

```sqf
["my_mod_special_vehicle", createHashMapFromArray [
    ["targetMode", "CUSTOM_HANDLER"],
    ["handler", {
        params ["_assetId", "_asset", "_targetVehicle", "_repairPointId", "_repairPoint"];
        // Perform the real recovery through the mod/framework in use.
        // Return true only once the vehicle has reached the repair point.
        false
    }]
]]
```

Alternatively, keep the 2.5.0 global callback `rav_vehicle_recovery_custom_handler`. The callback receives `[_assetId, _assetRecord, _targetVehicle, _repairPointId, _repairPointRecord]`. It must do the physical recovery itself and return `true`, or a HashMap with `complete = true`, only after the vehicle is physically at the repair point.

## Register recovery platforms

Existing usage is unchanged:

```sqf
["recovery_tank_1", recoveryVehicle, 70, 12] call rav_fnc_registerVehicleRecoveryAsset;
```

A modded nonstandard platform must have `platformEligible = true` in its class/simulation profile before registration succeeds. It still needs a living local AI driver, sufficient fuel, mobility, and less than the maximum registration damage.

## Recovery lifecycle

`RECOVERY_APPROACHING` → crew evacuation → `TOWING` (native CarX tow or rope-only tracked winch) → `RETURNING_TO_SERVICE` → stocked repair/service → crew restoration/replacement → `AVAILABLE`.

Player-occupied or non-local target crew are not forcibly moved. Recovery waits for safe AI-only crew evacuation or reports external recovery as required. Existing repair-point stock rules still apply; no spare parts, vehicles, or personnel are generated.

## Mission controls

The 2.5.0 controls remain available:

```sqf
missionNamespace setVariable ["rav_combat_asset_recovery_enabled", true];
missionNamespace setVariable ["rav_combat_asset_recovery_damage_threshold", 0.75];
missionNamespace setVariable ["rav_combat_asset_recovery_attach_distance", 20];
missionNamespace setVariable ["rav_combat_asset_recovery_arrival_distance", 25];
missionNamespace setVariable ["rav_combat_asset_recovery_timeout", 1800];
```

## Test

Run on a dedicated server in a disposable mission:

```sqf
[] execVM "tests\\tracked_vehicle_recovery_smoke.sqf";
```

The smoke test validates profile resolution and guardrails without creating vehicles, attaching ropes, or issuing movement orders. It does not replace live physics, mod-compatibility, multiplayer-locality, or recovery route testing.
