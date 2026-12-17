# Patch Manifest — RAV_HC_AI 2.7.0

Overlay patch for the existing project. Extract the archive into the project root and preserve paths. The archive contains only files added or changed for this milestone, plus a small integration patch for two existing files.

## New files
- `addons/rav_logistics/functions/fnc_manageSupplyNetwork.sqf`
- `addons/rav_logistics/functions/fnc_getSupplyReadinessReport.sqf`
- `docs/BATTLEFIELD_LOGISTICS_2.7.md`
- `docs/CHANGELOG_MILESTONE_2.7.0.md`
- `tests/battlefield_logistics_smoke.sqf`

## Modified files
- `addons/rav_logistics/config.cpp`

## Existing-file integration patch
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `mod.cpp`

Apply `integration_2.7.0.patch` from the repository root. It calls the network manager and readiness report from the commander cycle and updates project version metadata.

## Baseline
- Repository: `LtJBrown/-RAV_HC_AI`
- Branch: `main`
- Baseline version: `2.6.0`
- Baseline commit inspected: `25cb9af6ff672a3858c61a38f89bd96300f3440c`

## Installation
1. Extract the archive into the existing project root.
2. Apply `integration_2.7.0.patch` from the project root.
3. Rebuild `rav_logistics.pbo` and `rav_commander.pbo` with Addon Builder.
4. Update the mission's supply point roles and optional stock-target controls as documented in `BATTLEFIELD_LOGISTICS_2.7.md`.
5. Ensure existing transport assets are registered; no transport assets are created by this feature.
6. Run `tests/battlefield_logistics_smoke.sqf` on a disposable dedicated-server mission.

## Validation caveat
Static structure and archive checks only. No Arma Addon Builder compile or dedicated-server simulation was run. Physical convoy routing, inventory transfer, and multiplayer locality require in-game validation.
