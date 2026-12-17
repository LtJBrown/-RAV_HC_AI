# Patch manifest — RAV HC AI 3.1.0

## New/replacement files

- `addons/rav_compat/config.cpp` — replacement compatibility PBO config with NR6 patch alias and module class identities.
- `addons/rav_compat/functions/fnc_compatInitModule.sqf` — queues Eden module instances.
- `addons/rav_compat/functions/fnc_compatPostInit.sqf` — scans and processes modules after initialization.
- `addons/rav_compat/functions/fnc_applyCompatModule.sqf` — translates supported module configuration into RAV state.
- `docs/NR6_COMPATIBILITY_MATRIX.md` — explicit module parity status.
- `docs/THIRD_PARTY_NOTICES.md` — NR6-HAL source attribution/license notice.
- `docs/RELEASE_NOTES_3.1.0.md` — release scope and validation disclaimer.
- `tests/nr6_compatibility_smoke.sqf` — class, patch alias, and function-registration smoke test.
- `APPLY_3.1.0.txt` — repository application and build instructions.

## Integration patch targets

- `addons/rav_core/functions/fnc_serverLoop.sqf`
- `addons/rav_commander/functions/fnc_buildPlan.sqf`
- `addons/rav_commander/functions/fnc_scanContacts.sqf`
- `addons/rav_commander/functions/fnc_reportContact.sqf`
- `README.md`
- `docs/ADDON_BUILDER_GUIDE.md`
- `mod.cpp`

## Important

This package is an offline source patch. It has not been pushed to GitHub, compiled into PBOs, or runtime tested in Arma 3. Do not replace a production mod until the build and runtime test matrix passes.
