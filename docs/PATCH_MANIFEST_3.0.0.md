# RAV HC AI 3.0.0 — maintenance patch manifest

Overlay for repository `LtJBrown/-RAV_HC_AI`, branch `main`, inspected baseline commit `291ab1f3d734032792f99e1054056cb5d06bfdee`.

## Full-file replacements
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_commander/config.cpp`
- `addons/rav_logistics/config.cpp`
- `addons/rav_transport/functions/fnc_unregisterTransport.sqf`
- `addons/rav_transport/functions/fnc_releaseTransport.sqf`
- `docs/ADDON_BUILDER_GUIDE.md`

## New files
- `docs/RELEASE_NOTES_3.0.0.md`
- `docs/CHANGELOG_MAINTENANCE_3.0.0.md`
- `docs/PATCH_MANIFEST_3.0.0.md`
- `tests/release_integrity_smoke.sqf`

## Unified-diff integration
Apply `integration_3.0.0_maintenance.patch` from the repository root. It updates:
- `addons/rav_commander/functions/fnc_runCommander.sqf` — live logistics planner/report calls and commander-state publication.
- `README.md` — current release marker and source/runtime status.
- `docs/ARCHITECTURE.md` — passenger/supply delivery state machine descriptions.
- `docs/ROADMAP.md` — current 3.0.0 implementation and validation status.

## Installation
1. Extract this overlay into the repository root, overwriting only the listed full-file replacements.
2. Run `git apply integration_3.0.0_maintenance.patch` from the repository root.
3. Rebuild all seven addon PBOs using `docs/ADDON_BUILDER_GUIDE.md`.
4. Run `tests/release_integrity_smoke.sqf` on a disposable dedicated-server mission.
5. Run the existing logistics and commander smoke tests.
6. Validate passenger transport, supply convoy movement, failed delivery reconciliation, combat support, recovery platforms, and locality handling on the real mod set.

## Validation limits
The overlay was checked against source excerpts from the baseline and for archive/patch structure. No PBO build or in-game runtime test was performed in this environment.
