# Patch Manifest — RAV_HC_AI 2.3.0

Overlay patch. Extract into the existing `RAV_HC_AI` project root. Only new or modified files are included; no unchanged files are packaged.

## New files
- `addons/rav_commander/functions/fnc_claimCombatTarget.sqf`
- `addons/rav_commander/functions/fnc_evaluateCombatWeaponEnvelope.sqf`
- `tests/combat_deconfliction_smoke.sqf`
- `docs/COMBAT_ENGAGEMENT_COORDINATION_2.3.md`
- `docs/CHANGELOG_MILESTONE_2.3.0.md`
- `docs/PATCH_MANIFEST_2.3.0.md`

## Modified files
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_executeCombatSupport.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `mod.cpp`

## Removed files
- None.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `5bb79a793f856bd017308ec8ed45cc55f1070b6f`
- Baseline milestone: 2.2.0 Weapon-Aware Targeting & Ammunition Conservation

## Installation
Extract over the existing project root, preserving paths. Rebuild `rav_commander.pbo` and `rav_core.pbo`. `mod.cpp` is metadata only.

## Validation caveat
Static source/configuration checks and ZIP integrity/manifest verification only. No Addon Builder compile or Arma runtime test has been performed.

## Build note
- Weapon-envelope evaluation enumerates weapon muzzles and uses Arma `compatibleMagazines [weapon, muzzle]` so direct magazines and configured magazine wells are resolved per muzzle.
