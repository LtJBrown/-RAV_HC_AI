# Patch Manifest — RAV_HC_AI 2.0.1

Baseline: GitHub `main` commit `c050aba75cebaf33f5bd3a00872b9157d2543722` (2026-12-16T23:58:23Z).

This is a changed-files-only patch. Extract it over the existing `RAV_HC_AI` project root. No files are removed, so a full-project archive is not required.

## New implementation/documentation files
- `addons/rav_commander/functions/fnc_assessCombatSupportTarget.sqf`
- `docs/BUILD_STATUS_2.0.1.md`
- `docs/CHANGELOG_MILESTONE_2.0.1.md`

## Modified files
- `README.md`
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_executeCombatSupport.sqf`
- `addons/rav_commander/functions/fnc_processCombatSupport.sqf`
- `addons/rav_commander/functions/fnc_releaseCombatSupport.sqf`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/functions/fnc_runDiagnostics.sqf`
- `docs/ROADMAP.md`
- `docs/TACTICAL_DOCTRINE.md`
- `docs/TEST_PLAN.md`
- `mod.cpp`
- `tests/README.md`
- `tests/combat_execution_smoke.sqf`

## Patch accounting
- New implementation/documentation files: 3
- Modified existing files: 14
- Removed files: 0
- Manifest: 1 additional release-metadata file
- Total ZIP entries: 18

## Validation summary
- 95 SQF/config/header files structurally checked; no delimiter, string, or comment-state errors.
- 70 `CfgFunctions` registrations matched 70 SQF function sources.
- 66 internal `rav_fnc_*` references resolved.
- All seven addon prefix files present; five configured function roots match their prefixes.
- `mod.cpp` version 2.0.1; core pre-init and XEH pre-init 2.0.1-dev.
- ZIP entry list compared exactly to the manifest file list.
- Addon Builder compilation and Arma runtime tests not performed.
