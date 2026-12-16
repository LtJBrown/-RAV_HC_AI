# Patch Manifest — RAV_HC_AI 1.8.0

Apply this patch over the 1.7.0 source tree. Extract with paths preserved. No files are removed.

## Added files
- `addons/rav_commander/functions/fnc_updateAttackMovementPhases.sqf`
- `docs/BUILD_STATUS_1.8.0.md`
- `docs/CHANGELOG_MILESTONE_1.8.0.md`
- `docs/PATCH_MANIFEST_1.8.0.md`
- `tests/coordinated_attack_smoke.sqf`

## Modified files
- `README.md`
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_applyTacticalPosture.sqf`
- `addons/rav_commander/functions/fnc_coordinateObjectiveOperations.sqf`
- `addons/rav_commander/functions/fnc_getObjectiveTaskPosition.sqf`
- `addons/rav_commander/functions/fnc_issueObjectiveWaypoint.sqf`
- `addons/rav_commander/functions/fnc_processAssignments.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_commander/functions/fnc_updateObjectiveOperations.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/functions/fnc_runDiagnostics.sqf`
- `docs/ROADMAP.md`
- `docs/TACTICAL_DOCTRINE.md`
- `docs/TEST_PLAN.md`
- `mod.cpp`
- `tests/README.md`

## Removed files
- None.

## Installation
Extract into the directory containing `RAV_HC_AI`, preserving paths. Rebuild `rav_commander.pbo` and `rav_core.pbo`. Run `tests/coordinated_attack_smoke.sqf` in a disposable mission after setting the three required test group variables.

## Baseline
- GitHub main commit: `d1ef2673603c00e65bb0de53d1b99874495630c3`.
