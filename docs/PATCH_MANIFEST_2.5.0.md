# Patch Manifest — RAV_HC_AI 2.5.0

Overlay patch. Extract into the existing `RAV_HC_AI` project root, preserving directory paths. Only files changed or added for milestone 2.5.0 are packaged; unchanged 2.4.0 files are intentionally excluded.

## New files
- `addons/rav_commander/functions/fnc_registerVehicleRecoveryAsset.sqf`
- `addons/rav_commander/functions/fnc_unregisterVehicleRecoveryAsset.sqf`
- `addons/rav_commander/functions/fnc_processCombatAssetRecovery.sqf`
- `addons/rav_commander/functions/fnc_replenishCombatAssetCrew.sqf`
- `docs/VEHICLE_RECOVERY_AND_CREW_REPLACEMENT_2.5.md`
- `docs/CHANGELOG_MILESTONE_2.5.0.md`
- `docs/PATCH_MANIFEST_2.5.0.md`
- `tests/combat_asset_recovery_smoke.sqf`

## Modified files
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_manageCombatAssets.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_commander/functions/fnc_registerCombatAsset.sqf`
- `addons/rav_logistics/functions/fnc_serviceAtSupplyPoint.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `mod.cpp`

## Removed files
- None.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `309111d4883e189734f7bbf7c4a44f255dcca263`
- Baseline milestone: 2.4.0 Combat Asset Management

## Installation
Extract over the existing project root. Rebuild `rav_commander.pbo`, `rav_logistics.pbo`, and `rav_core.pbo`. `mod.cpp` is metadata only.

## Validation caveat
Static SQF/configuration structure, registration/source, manifest, and ZIP integrity checks only. No Arma 3 Addon Builder compile or in-game runtime test has been performed.
