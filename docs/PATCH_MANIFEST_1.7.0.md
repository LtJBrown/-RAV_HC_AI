# Patch Manifest — 1.7.0

Extract the ZIP into the directory containing the existing `RAV_HC_AI` folder. Preserve the paths as archived and allow modified files to overwrite existing files. This patch does not delete files.

## Added
- `addons/rav_commander/functions/fnc_assessAssignmentMovement.sqf`
- `addons/rav_commander/functions/fnc_planRouteRecovery.sqf`
- `docs/CHANGELOG_MILESTONE_1.7.0.md`
- `docs/BUILD_STATUS_1.7.0.md`
- `docs/PATCH_MANIFEST_1.7.0.md`
- `tests/movement_recovery_smoke.sqf`

## Modified
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_processAssignments.sqf`
- `addons/rav_commander/functions/fnc_coordinateObjectiveOperations.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_core/functions/fnc_runDiagnostics.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `README.md`
- `mod.cpp`
- `docs/ROADMAP.md`
- `docs/TEST_PLAN.md`
- `tests/README.md`

## Removed
- None.

## Installation
1. Back up the existing mod source.
2. Extract this patch over the existing `RAV_HC_AI` source root.
3. Rebuild the `rav_commander` and `rav_core` PBOs.
4. Run `tests/movement_recovery_smoke.sqf` on the server in a disposable mission.
