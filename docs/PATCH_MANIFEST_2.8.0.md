# Patch Manifest — RAV_HC_AI 2.8.0

Overlay patch for repository `LtJBrown/-RAV_HC_AI`. Extract the archive into the project root and preserve paths. Only files added or modified by this milestone are included.

## Modified existing source files
- `addons/rav_logistics/functions/fnc_manageSupplyNetwork.sqf`
- `addons/rav_logistics/functions/fnc_getSupplyReadinessReport.sqf`

## Existing-file integration patch
- `integration_2.8.0.patch` updates `addons/rav_commander/functions/fnc_runCommander.sqf` and `mod.cpp`.

## New files
- `docs/BATTLEFIELD_LOGISTICS_2.8.md`
- `docs/CHANGELOG_MILESTONE_2.8.0.md`
- `docs/PATCH_MANIFEST_2.8.0.md`
- `tests/logistics_reliability_smoke.sqf`

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline commit: `0ea590a31c05b1bb01fe04e8a4098e836a8f40a6`
- Repository metadata at audit time: default branch `main`, push permission reported true.
- Audited `mod.cpp` version: `2.6.0`.
- Audited supply functions: 2.7.0 manager/report registered, but not called by `fnc_runCommander.sqf`.

## Installation
1. Extract the ZIP into the existing project root.
2. Apply `integration_2.8.0.patch` from the project root.
3. Rebuild the logistics and commander PBOs.
4. Confirm `mod.cpp` reports `2.8.0`.
5. Run `tests/logistics_reliability_smoke.sqf` in a disposable dedicated-server mission.
6. Test actual transport registration, convoy routing, loading/unloading, timeout recovery, and stock reconciliation on the mission's mod set.

## Validation limits
No Arma runtime or Addon Builder compiler is available in this build environment. The patch is not a claim of in-game validation.
