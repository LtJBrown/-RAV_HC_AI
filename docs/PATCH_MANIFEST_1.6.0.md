# RAV_HC_AI 1.6.0 Patch Manifest

- Baseline repository: `LtJBrown/-RAV_HC_AI`
- Baseline branch: `main`
- Baseline commit: `b27e7c2972dde3ef7a2b89844247e4c87d956fc5`
- Release: `1.6.0` — Approach and Overwatch Planning
- Archive policy: changed/new files only; preserve the internal `RAV_HC_AI/` directory structure when extracting.

## Summary
- Added files (including this manifest): **6**
- Modified files: **16**
- Removed files: **0**
- Patch ZIP total: **22 files**

## Added files
- `RAV_HC_AI/addons/rav_commander/functions/fnc_evaluateApproachRoute.sqf`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_selectOverwatchPosition.sqf`
- `RAV_HC_AI/docs/BUILD_STATUS_1.6.0.md`
- `RAV_HC_AI/docs/CHANGELOG_MILESTONE_1.6.0.md`
- `RAV_HC_AI/tests/approach_overwatch_smoke.sqf`
- `RAV_HC_AI/docs/PATCH_MANIFEST_1.6.0.md`

## Modified files
- `RAV_HC_AI/README.md`
- `RAV_HC_AI/addons/rav_commander/config.cpp`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_buildPlan.sqf`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_coordinateObjectiveOperations.sqf`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_getObjectiveTaskPosition.sqf`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_processAssignments.sqf`
- `RAV_HC_AI/addons/rav_commander/functions/fnc_runCommander.sqf`
- `RAV_HC_AI/addons/rav_core/XEH_preInit.sqf`
- `RAV_HC_AI/addons/rav_core/functions/fnc_preInit.sqf`
- `RAV_HC_AI/addons/rav_core/functions/fnc_runDiagnostics.sqf`
- `RAV_HC_AI/docs/ARCHITECTURE.md`
- `RAV_HC_AI/docs/ROADMAP.md`
- `RAV_HC_AI/docs/TACTICAL_DOCTRINE.md`
- `RAV_HC_AI/docs/TEST_PLAN.md`
- `RAV_HC_AI/mod.cpp`
- `RAV_HC_AI/tests/README.md`

## Installation
1. Back up the current RAV_HC_AI project.
2. Extract this ZIP into the directory containing the existing `RAV_HC_AI` folder.
3. Allow the listed files to overwrite their existing versions.
4. Do not delete or replace any unlisted project files.
5. Rebuild the commander addon PBO because this patch adds two registered commander functions and changes existing commander scripts/configuration.

## Removal status
No files were removed or renamed. A patch-only archive is therefore safe for this increment.
