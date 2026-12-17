# Patch Manifest — RAV_HC_AI 2.6.0

Overlay patch for the existing project. Extract into the `RAV_HC_AI` project root and preserve the listed paths. Only new or modified files are included.

## New files
- `addons/rav_commander/functions/fnc_getVehicleRecoveryProfile.sqf`
- `docs/CHANGELOG_MILESTONE_2.6.0.md`
- `docs/PATCH_MANIFEST_2.6.0.md`
- `docs/TRACKED_AND_MODDED_VEHICLE_RECOVERY_2.6.md`
- `tests/tracked_vehicle_recovery_smoke.sqf`

## Modified files
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_processCombatAssetRecovery.sqf`
- `addons/rav_commander/functions/fnc_registerVehicleRecoveryAsset.sqf`
- `addons/rav_commander/functions/fnc_replenishCombatAssetCrew.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `mod.cpp`

## Removed files
- None.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `8b3493cbab4c56c55e009a5db98762cf2647f513`
- Baseline milestone: 2.5.0 Asset Recovery and Crew Replacement

## Installation
1. Extract over the existing project root, preserving file paths.
2. Rebuild `rav_commander.pbo` and `rav_core.pbo`.
3. Update `mod.cpp` metadata as part of the project build.
4. Configure optional class/simulation recovery profiles in the server mission's `initServer.sqf`.

## Validation caveat
Static SQF/config structure, function registration/source checks, GitHub baseline checks, patch manifest parity, and ZIP integrity only. No Arma Addon Builder compilation or dedicated-server towing/physics test has been performed.

## Tow-mode guardrail
- `CAR_TOW` is used only when the resolved target simulation is `CarX`.
- `TRACKED_WINCH` uses a PhysX rope and does not use `setTowParent`.
- A custom vehicle simulation is not assumed to be towable unless a mission profile or custom handler explicitly opts it in.
