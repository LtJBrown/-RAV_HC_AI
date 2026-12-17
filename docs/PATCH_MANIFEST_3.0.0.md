# Patch Manifest — RAV_HC_AI 3.0.0

Overlay patch for `LtJBrown/-RAV_HC_AI`. Extract into the project root and preserve paths. Only files added or modified for this milestone are included.

## Full-file replacements
- `addons/rav_logistics/config.cpp`
- `addons/rav_logistics/functions/fnc_manageSupplyNetwork.sqf`
- `addons/rav_logistics/functions/fnc_getSupplyReadinessReport.sqf`
- `addons/rav_logistics/functions/fnc_processSupplyDeliveries.sqf`
- `mod.cpp`

## New files
- `addons/rav_logistics/functions/fnc_isSupplyDeliveryPhaseTimedOut.sqf`
- `tests/logistics_command_control_smoke.sqf`
- `docs/OPERATIONAL_LOGISTICS_3.0.md`
- `docs/CHANGELOG_MILESTONE_3.0.0.md`
- `docs/PATCH_MANIFEST_3.0.0.md`

## Existing-file patch
- `integration_3.0.0.patch` updates `addons/rav_commander/functions/fnc_runCommander.sqf` to call the supply planner, advance deliveries, publish readiness, and store both outputs in `rav_core_state`.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `882caf6633ccb88d09fd47be066e6b444a529bc3`
- The inspected HEAD contains the 2.9.0 watchdog helper, smoke test, documentation, and integration patch as files, but the 2.9.0 integration is not applied to the live commander/config/delivery processor. `mod.cpp` still reports 2.6.0.

## Installation
1. Extract the ZIP into the existing project root, overwriting only the listed full-file replacements.
2. From the repository root, run `git apply integration_3.0.0.patch`.
3. Rebuild the logistics and commander PBOs.
4. Confirm `mod.cpp` reports `3.0.0`.
5. Run `tests/logistics_command_control_smoke.sqf` on a disposable dedicated-server mission.
6. Validate dispatch priority, source reserves, convoy phases, cargo movement, timeouts, and manual stock reconciliation in-game.

## Validation limits
Static and archive checks only. No Arma Addon Builder compiler or dedicated-server runtime was available during this build. The smoke test must be run in Arma and is not represented as already passed.
