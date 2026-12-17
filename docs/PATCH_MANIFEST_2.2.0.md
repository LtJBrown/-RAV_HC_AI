# Patch Manifest — RAV_HC_AI 2.2.0

This is an overlay patch. Extract it into the existing `RAV_HC_AI` project root, preserving the paths below. No unchanged project files are included.

## New files
- `addons/rav_commander/functions/fnc_selectCombatTurret.sqf`
- `addons/rav_commander/functions/fnc_scoreCombatSupportTarget.sqf`
- `tests/combat_target_prioritization_smoke.sqf`
- `docs/COMBAT_TARGET_PRIORITIZATION_2.2.md`
- `docs/CHANGELOG_MILESTONE_2.2.0.md`
- `docs/PATCH_MANIFEST_2.2.0.md`

## Modified files
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_assessCombatAssetReadiness.sqf`
- `addons/rav_commander/functions/fnc_executeCombatSupport.sqf`
- `addons/rav_commander/functions/fnc_registerCombatAsset.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `mod.cpp`

## Removed files
- None.

## Build baseline
- GitHub repository: `LtJBrown/-RAV_HC_AI`
- Baseline branch: `main`
- Baseline commit: `13851f1c12af99022ad13a755a6b0dc864d52d40`

## Installation
Extract over the existing `RAV_HC_AI` source folder. Rebuild `rav_commander.pbo` and `rav_core.pbo`. The `mod.cpp` update is metadata only.

## Validation caveat
This patch has static source/configuration and ZIP integrity checks only. It has not been compiled with Arma 3 Tools Addon Builder or tested in an Arma runtime.
