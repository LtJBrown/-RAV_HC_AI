# Patch Manifest — RAV_HC_AI 2.9.0

Overlay patch for `LtJBrown/-RAV_HC_AI`. Extract into the project root and preserve paths. The archive contains only files added for 2.9.0 and a unified patch for existing files modified by this milestone.

## New files
- `addons/rav_logistics/functions/fnc_isSupplyDeliveryPhaseTimedOut.sqf`
- `tests/supply_delivery_watchdog_smoke.sqf`
- `docs/SUPPLY_DELIVERY_WATCHDOG_2.9.md`
- `docs/CHANGELOG_MILESTONE_2.9.0.md`
- `docs/PATCH_MANIFEST_2.9.0.md`

## Existing files modified by `integration_2.9.0.patch`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_logistics/config.cpp`
- `addons/rav_logistics/functions/fnc_processSupplyDeliveries.sqf`
- `addons/rav_logistics/functions/fnc_getSupplyReadinessReport.sqf`
- `mod.cpp`

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `888530517ef448475964f650d3438e738f55323b`
- Latest inspected source contains the 2.8.0 manager and report refinements.
- The audited commander did not invoke those functions, and `mod.cpp` still reported `2.6.0`.

## Installation
1. Extract the archive into the existing project root.
2. From the project root, run `git apply integration_2.9.0.patch`.
3. Rebuild the logistics and commander PBOs.
4. Add the optional timeout setting to `initServer.sqf` if a non-default timeout is required.
5. Run `tests/supply_delivery_watchdog_smoke.sqf` on a disposable dedicated-server mission.
6. Test convoy phase transitions, vehicle recovery, and stock reconciliation in-game.

## Validation limits
Static source and patch checks only. Arma Addon Builder compilation and dedicated-server/vehicle-physics tests were not available in this build environment.
