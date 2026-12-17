# Patch Manifest — RAV_HC_AI 2.4.0

Overlay patch. Extract into the existing `RAV_HC_AI` project root. Only new or modified files are included; unchanged files are not packaged.

## New files
- `addons/rav_commander/functions/fnc_manageCombatAssets.sqf`
- `docs/COMBAT_ASSET_MANAGEMENT_2.4.md`
- `docs/CHANGELOG_MILESTONE_2.4.0.md`
- `docs/PATCH_MANIFEST_2.4.0.md`
- `tests/combat_asset_management_smoke.sqf`

## Modified files
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_registerCombatAsset.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `mod.cpp`

## Removed files
- None.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `a21ed735b26d96676ee287a781faacd00e92ff3e`
- Baseline milestone: 2.3.0 Combat Engagement Coordination

## Installation
Extract over the existing project root, preserving paths. Rebuild `rav_commander.pbo` and `rav_core.pbo`. `mod.cpp` is metadata only.

## Validation caveat
Static source/configuration checks and ZIP integrity/manifest verification only. No Addon Builder compile or Arma runtime test has been performed.
